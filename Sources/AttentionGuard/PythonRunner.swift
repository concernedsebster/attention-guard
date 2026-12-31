import Foundation

/// Runs the code of the person with the Python of this Mac: without network, without writing files, and for 5 seconds at most.
enum PythonRunner {
    struct Result: Equatable {
        struct Check: Codable, Equatable {
            let passed: Bool
            /// What the code gave, and what it must give. Empty if there is nothing exact to say.
            let detail: String
        }
        var output = ""
        var error: String?
        var checks: [Check] = []
        var isStopped = false
    }

    static let seconds = 5.0

    /// The stub in /usr/bin asks to install the developer tools, so it is not in this list.
    /// Looked up each time, so a new Python works at once.
    static var interpreter: String? { [
        "/Library/Frameworks/Python.framework/Versions/Current/bin/python3", "/opt/homebrew/bin/python3", "/usr/local/bin/python3",
        "/Library/Developer/CommandLineTools/usr/bin/python3", "/Applications/Xcode.app/Contents/Developer/usr/bin/python3",
    ].first(where: FileManager.default.isExecutableFile) }

    private static let rules = """
    (version 1)(allow default)(deny network-outbound)(deny network-inbound)(deny network-bind)(deny file-write*)(allow file-write* (literal "/dev/null"))
    """

    /// Gets JSON with the code and the checks, and prints JSON. Each check runs the code again, so one check cannot disturb the next.
    static let harness = #"""
    import io, json, sys, traceback, types
    job = json.load(sys.stdin)
    if job["libraries"]:
        module = sys.modules["libraries"] = types.ModuleType("libraries")
        exec(job["libraries"], module.__dict__)
    real = sys.stdout

    class Screen(io.StringIO):
        def write(self, text):
            if self.tell() > 50000: raise RuntimeError("Too much output. Look for a loop that prints without an end.")
            return super().write(text)

    def explain(error):
        line = None
        if isinstance(error, SyntaxError) and error.filename == "main.py": line = error.lineno
        for frame in traceback.extract_tb(error.__traceback__):
            if frame.filename == "main.py": line = frame.lineno
        text = type(error).__name__ + ": " + (error.msg if isinstance(error, SyntaxError) else str(error))
        return ("Line %d: " % line if line else "") + text

    def run():
        space, screen, problem = {"__name__": "__main__"}, Screen(), None
        sys.stdout = screen
        try: exec(compile(job["code"], "main.py", "exec"), space)
        except BaseException as error: problem = explain(error)
        finally: sys.stdout = real
        return space, screen.getvalue(), problem

    def check(source):
        space, out, problem = run()
        if problem: return {"passed": False, "detail": problem}
        details = []
        def gives(expression, wanted):
            try: got = eval(expression, space)
            except BaseException as error:
                details.append("%s must give %r. It stops with %s" % (expression, wanted, explain(error)))
                return False
            if type(got) is type(wanted) and got == wanted: return True
            details.append("%s must give %r. Your code gives %r." % (expression, wanted, got))
            return False
        def raises(expression, kind):
            try: got = eval(expression, space)
            except kind: return True
            except BaseException as error:
                details.append("%s must raise %s. It raises %s" % (expression, kind.__name__, explain(error)))
                return False
            details.append("%s must raise %s. Your code gives %r." % (expression, kind.__name__, got))
            return False
        def prints(*lines):
            shown = [line.strip() for line in out.strip().splitlines()]
            if shown == list(lines): return True
            details.append("It must print:\n%s\nYour code prints:\n%s" % ("\n".join(lines), "\n".join(shown[:12]) or "nothing"))
            return False
        space.update(gives=gives, raises=raises, prints=prints, out=out, code=job["code"])
        sys.stdout = Screen()
        try:
            exec("def __check():\n" + "\n".join("    " + line for line in source.splitlines()), space)
            passed = space["__check"]() is True
        except BaseException as error:
            passed = False
            details.append(explain(error))
        finally: sys.stdout = real
        return {"passed": passed, "detail": "" if passed else "\n".join(details)[:600]}

    _, output, problem = run()
    json.dump({"output": output, "error": problem, "checks": [check(source) for source in job["checks"]]}, real)
    """#

    static func run(_ code: String, checks: [String] = []) async -> Result {
        let process = Process()
        return await withTaskCancellationHandler {
            await withCheckedContinuation { done in
                DispatchQueue.global(qos: .userInitiated).async { done.resume(returning: start(process, code, checks)) }
            }
        } onCancel: {
            // The person typed on, so nobody needs this answer. Without this, endless loops would pile up.
            if process.isRunning { kill(process.processIdentifier, SIGKILL) }
        }
    }

    private static func start(_ process: Process, _ code: String, _ checks: [String]) -> Result {
        guard let interpreter else { return Result(error: "There is no Python on this Mac. Install it from python.org, and open this window again.") }
        let input = Pipe(), output = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/sandbox-exec")
        // -I leaves out the settings and the folders of the person. -B writes no cache.
        process.arguments = ["-p", rules, interpreter, "-I", "-B", "-X", "utf8", "-c", harness]
        process.environment = ["PATH": "/usr/bin:/bin"]
        process.currentDirectoryURL = URL(fileURLWithPath: "/")
        process.standardInput = input
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        guard let job = try? JSONSerialization.data(withJSONObject: [
            "code": code, "checks": checks, "libraries": code.contains("fastapi") || code.contains("pydantic") ? libraries : "",
        ]) else { return Result(error: "The code could not be read.") }
        do { try process.run() } catch { return Result(error: "Python did not start: \(error.localizedDescription)") }
        let stop = DispatchWorkItem { kill(process.processIdentifier, SIGKILL) }
        DispatchQueue.global().asyncAfter(deadline: .now() + seconds, execute: stop)
        // The code is far smaller than the room in a pipe, so this does not wait.
        try? input.fileHandleForWriting.write(contentsOf: job)
        try? input.fileHandleForWriting.close()
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        stop.cancel()
        if process.terminationReason == .uncaughtSignal {
            return Result(error: "Stopped after \(Int(seconds)) seconds. Look for a loop that does not end.", isStopped: true)
        }
        struct Answer: Decodable { let output: String, error: String?, checks: [Result.Check] }
        guard let answer = try? JSONDecoder().decode(Answer.self, from: data) else { return Result(error: "Python gave no answer. Try again.") }
        return Result(output: answer.output, error: answer.error, checks: answer.checks)
    }
}
