extension Course {
    static let backend = chapter("Backend", #"""
=== handler | Answer a request
--- text
A **backend** is a program that waits for requests and answers them. A browser asks "GET /users/1", and the server sends back a status and some data.
Below all the tools, it is a function: a request goes in, and a response comes out. We use dictionaries for both.
--- code
def handle(request):
    if request["path"] == "/health":
        return {"status": 200, "body": {"ok": True}}
    return {"status": 404, "body": {"error": "not found"}}

print(handle({"method": "GET", "path": "/health"}))
--- prints
{'status': 200, 'body': {'ok': True}}
--- text
The status tells the caller what happened: 200 is fine, 201 means that something was created, 400 is a bad request, and 404 means that it does not exist.
The **method** says what the caller wants. `GET` reads and `POST` creates.
--- task
Write handle(request) for a list of notes. GET /notes answers 200 with {"notes": notes}. POST /notes adds request["body"]["text"] to the notes, and answers 201 with {"text": ...}. Everything else answers 404 with {"error": "not found"}.
--- start
notes = ["Buy milk"]


def handle(request):
    method = request["method"]
    path = request["path"]
    # Your code

    return {"status": 404, "body": {"error": "not found"}}


print(handle({"method": "GET", "path": "/notes"}))
--- answer
notes = ["Buy milk"]


def handle(request):
    method = request["method"]
    path = request["path"]
    if path == "/notes" and method == "GET":
        return {"status": 200, "body": {"notes": notes}}
    if path == "/notes" and method == "POST":
        text = request["body"]["text"]
        notes.append(text)
        return {"status": 201, "body": {"text": text}}
    return {"status": 404, "body": {"error": "not found"}}


print(handle({"method": "GET", "path": "/notes"}))
--- check GET /notes shows the notes
return gives('handle({"method": "GET", "path": "/notes"})', {'status': 200, 'body': {'notes': ['Buy milk']}})
> Check both the path and the method. and joins two conditions.
--- check POST /notes answers 201
return gives('handle({"method": "POST", "path": "/notes", "body": {"text": "Walk"}})', {'status': 201, 'body': {'text': 'Walk'}})
> The text is two steps deep: request["body"]["text"].
--- check The new note is in the list after that
handle({'method': 'POST', 'path': '/notes', 'body': {'text': 'Walk'}})
return gives('handle({"method": "GET", "path": "/notes"})["body"]', {'notes': ['Buy milk', 'Walk']})
> Append the text to notes before you answer.
--- check Everything else is 404
return gives('handle({"method": "DELETE", "path": "/notes"})["status"]', 404) and gives('handle({"method": "GET", "path": "/x"})["status"]', 404)
> Keep the last line of the function.
--- hint
You need two ifs above the last return.
--- hint
The first is `if path == "/notes" and method == "GET":`.
--- hint
For POST: read the text, `notes.append(text)`, and return status 201.
=== urls | Read an address
--- text
An address has parts: `https://shop.example/search?q=tea&page=2`. After the host comes the **path**. After the `?` come the **query parameters**, with `&` between them.

Some signs have a meaning in an address, so they are written in code. A space becomes `%20` or `+`. Python reads and writes this for you.
--- code
from urllib.parse import urlsplit, parse_qs, urlencode

parts = urlsplit("https://shop.example/search?q=green+tea&page=2")
print(parts.path)
print(parse_qs(parts.query))
print(urlencode({"q": "a & b"}))
--- prints
/search
{'q': ['green tea'], 'page': ['2']}
q=a+%26+b
--- text
Each value is a list, because a name can come twice: `?tag=a&tag=b`. And each value is a text. The caller can write anything there.
--- task
Write read_search(url). It returns {"q": ..., "page": ..., "tags": [...]}. q is an empty text if it is missing. page is a number, and 1 if it is missing, not a number, or below 1. tags has all values of tag. Then write next_link(path, q, page), which returns an address for the next page, such as "/search?q=tea&page=3".
--- start
from urllib.parse import parse_qs, urlencode, urlsplit


def read_search(url):
    query = parse_qs(urlsplit(url).query)


def next_link(path, q, page):
    pass


print(read_search("/search?q=green+tea&page=2&tag=hot"))
print(next_link("/search", "tea", 2))
--- answer
from urllib.parse import parse_qs, urlencode, urlsplit


def read_search(url):
    query = parse_qs(urlsplit(url).query)
    try:
        page = max(1, int(query.get("page", ["1"])[0]))
    except ValueError:
        page = 1
    return {"q": query.get("q", [""])[0], "page": page, "tags": query.get("tag", [])}


def next_link(path, q, page):
    return path + "?" + urlencode({"q": q, "page": page + 1})


print(read_search("/search?q=green+tea&page=2&tag=hot"))
print(next_link("/search", "tea", 2))
--- check A full address is read
return gives('read_search("https://x.y/search?q=green+tea&page=2&tag=a&tag=b")', {'q': 'green tea', 'page': 2, 'tags': ['a', 'b']})
> The values are lists. Take the first with [0], but keep the whole list for the tags.
--- check Missing parts have good first values
return gives('read_search("/search")', {'q': '', 'page': 1, 'tags': []})
> get can give a list as its second choice: query.get("q", [""])[0].
--- check A bad page becomes 1
return gives('read_search("/s?page=abc")["page"]', 1) and gives('read_search("/s?page=-4")["page"]', 1)
> int raises a ValueError for abc. max(1, number) lifts small numbers.
--- check next_link writes a safe address
return gives('next_link("/search", "tea & milk", 2)', '/search?q=tea+%26+milk&page=3')
> Let urlencode do the work. An f-string would break at the & sign.
--- hint
`query.get("tag", [])` is all that you need for the tags.
--- hint
Put `int(query.get("page", ["1"])[0])` into a try.
--- hint
`path + "?" + urlencode({"q": q, "page": page + 1})`
=== rawhttp | Under the hood
--- text
What does a server really get? Text. **HTTP** is a simple form: one line with the method and the path, then **headers** with details, then an empty line, then the body. The lines end with `\r\n`.
--- code
raw = "GET /tea HTTP/1.1\r\nHost: shop.example\r\nAccept: text/html\r\n\r\n"
head, body = raw.split("\r\n\r\n", 1)
lines = head.split("\r\n")
print(lines[0])
print(lines[1:])
--- prints
GET /tea HTTP/1.1
['Host: shop.example', 'Accept: text/html']
--- text
The names of headers have no fixed capital letters: `Content-Type` and `content-type` are the same. So store them in small letters.

A framework does this for you. But when something is strange, you will look at exactly this text, and now you can read it.
--- task
Write parse_request(raw), which returns {"method", "path", "headers", "body"}. The headers are a dictionary with names in small letters. Then write build_response(status, reason, body), which returns the text of a response: "HTTP/1.1 200 OK", a header "Content-Length" with the number of bytes in the body, an empty line, and the body.
--- start
def parse_request(raw):
    head, body = raw.split("\r\n\r\n", 1)
    lines = head.split("\r\n")


def build_response(status, reason, body):
    pass


raw = "POST /tea HTTP/1.1\r\nHost: shop.example\r\nContent-Type: text/plain\r\n\r\ngreen"
print(parse_request(raw))
--- answer
def parse_request(raw):
    head, body = raw.split("\r\n\r\n", 1)
    lines = head.split("\r\n")
    method, path, version = lines[0].split(" ")
    headers = {}
    for line in lines[1:]:
        name, value = line.split(":", 1)
        headers[name.strip().lower()] = value.strip()
    return {"method": method, "path": path, "headers": headers, "body": body}


def build_response(status, reason, body):
    size = len(body.encode("utf-8"))
    return f"HTTP/1.1 {status} {reason}\r\nContent-Length: {size}\r\n\r\n{body}"


raw = "POST /tea HTTP/1.1\r\nHost: shop.example\r\nContent-Type: text/plain\r\n\r\ngreen"
print(parse_request(raw))
--- check The first line and the body are read
r = parse_request("POST /tea HTTP/1.1\r\nHost: x\r\n\r\ngreen")
return (r['method'], r['path'], r['body']) == ('POST', '/tea', 'green')
> The first line has three parts with a space between them.
--- check The headers are a dictionary
return parse_request("GET / HTTP/1.1\r\nHost: localhost:8000\r\nX-ID:  7 \r\n\r\n")['headers'] == {'host': 'localhost:8000', 'x-id': '7'}
> A value can have a colon in it. split(":", 1) cuts only at the first one.
--- check The response has the right form
return gives('build_response(200, "OK", "hi")', 'HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nhi')
> After the last header come two line ends.
--- check The length counts bytes
return 'Content-Length: 5\r\n' in build_response(200, 'OK', 'café')
> The letter é needs two bytes. body.encode("utf-8") gives the bytes, and len counts them.
--- hint
`method, path, version = lines[0].split(" ")`
--- hint
For each line in `lines[1:]`: `name, value = line.split(":", 1)`, and clean both with strip.
--- hint
The size is `len(body.encode("utf-8"))`.
=== validation | Trust nothing
--- text
Anybody can send anything to a server. So a backend checks each value before it uses it. This is called **validation**.
`isinstance` asks for the kind of a value. A missing key gives `None` with `get`.
--- code
body = {"name": "Ada", "age": "36"}
print(isinstance(body.get("name"), str))
print(isinstance(body.get("age"), int))
print(body.get("email"))
--- prints
True
False
None
--- text
Collect all the problems, and send them together. A caller who gets one error at a time must try again and again.
In a real project, a library such as Pydantic does this from your type hints. It is good to know what happens inside.
--- task
Write validate(body). It returns a list of problems, in this order. If name is not a text, or is empty after strip: "name is required". If email is not a text with an @ in it: "email is not valid". If password is not a text with at least 8 characters: "password is too short".
--- start
def validate(body):
    problems = []

    name = body.get("name")
    if not isinstance(name, str) or not name.strip():
        problems.append("name is required")

    # Check email and password.

    return problems


print(validate({"name": "Ada"}))
--- answer
def validate(body):
    problems = []

    name = body.get("name")
    if not isinstance(name, str) or not name.strip():
        problems.append("name is required")

    email = body.get("email")
    if not isinstance(email, str) or "@" not in email:
        problems.append("email is not valid")

    password = body.get("password")
    if not isinstance(password, str) or len(password) < 8:
        problems.append("password is too short")

    return problems


print(validate({"name": "Ada"}))
--- check Good data has no problems
return gives('validate({"name": "Ada", "email": "a@b.co", "password": "12345678"})', [])
> 8 characters are enough.
--- check An empty body has all three problems
return gives('validate({})', ['name is required', 'email is not valid', 'password is too short'])
> Keep the order of the task. Do not return after the first problem.
--- check Wrong kinds do not crash it
return gives('validate({"name": 5, "email": 7, "password": 123456789})', ['name is required', 'email is not valid', 'password is too short'])
> len(123456789) stops the program. Ask isinstance first. or stops at the first True.
--- check An email needs an @
return gives('validate({"name": "Ada", "email": "ada", "password": "12345678"})', ['email is not valid'])
> "@" not in email asks if the sign is missing.
--- hint
Copy the shape of the check for name.
--- hint
For the email: `if not isinstance(email, str) or "@" not in email:`.
--- hint
For the password: `if not isinstance(password, str) or len(password) < 8:`.
=== pathparams | One route, many things
--- text
You do not write a route for each user. You write `/users/{id}`, and the part in braces fits anything. A framework compares the pattern with the path, piece by piece.
--- code
pattern = "/users/{id}".strip("/").split("/")
path = "/users/42".strip("/").split("/")
for wanted, real in zip(pattern, path):
    print(wanted, real)
--- prints
users users
{id} 42
--- text
`zip` goes through two lists at the same time, and stops at the end of the shorter one. So compare the lengths first.

`startswith` and `endswith` ask how a text begins and ends.
--- task
Write match(pattern, path). If the path fits, it returns a dictionary with the values of the braces. If not, it returns None. match("/users/{id}/orders/{number}", "/users/7/orders/3") is {"id": "7", "number": "3"}. A path without braces that fits gives {}. Then write find_route(routes, path), which goes through a list of (pattern, name) and returns (name, values) for the first that fits, or None.
--- start
def match(pattern, path):
    wanted = pattern.strip("/").split("/")
    real = path.strip("/").split("/")
    values = {}

    return values


def find_route(routes, path):
    pass


print(match("/users/{id}", "/users/42"))
--- answer
def match(pattern, path):
    wanted = pattern.strip("/").split("/")
    real = path.strip("/").split("/")
    if len(wanted) != len(real):
        return None
    values = {}
    for piece, part in zip(wanted, real):
        if piece.startswith("{") and piece.endswith("}"):
            values[piece[1:-1]] = part
        elif piece != part:
            return None
    return values


def find_route(routes, path):
    for pattern, name in routes:
        values = match(pattern, path)
        if values is not None:
            return name, values
    return None


print(match("/users/{id}", "/users/42"))
--- check It reads the values
return gives('match("/users/{id}/orders/{number}", "/users/7/orders/3")', {'id': '7', 'number': '3'})
> The name is the piece without its first and last sign: piece[1:-1].
--- check A path without braces fits itself
return gives('match("/health", "/health")', {})
> An empty dictionary means: it fits, and there are no values.
--- check Other paths give None
return gives('match("/users/{id}", "/users")', None) and gives('match("/users/{id}", "/users/1/x")', None) and gives('match("/users/{id}", "/books/1")', None)
> Compare the lengths first. Then each normal piece must be the same.
--- check find_route takes the first that fits
return gives('find_route([("/users/me", "me"), ("/users/{id}", "user")], "/users/me")', ('me', {})) and gives('find_route([("/users/me", "me"), ("/users/{id}", "user")], "/users/5")', ('user', {'id': '5'})) and gives('find_route([], "/x")', None)
> An empty dictionary counts as no. So ask for is not None.
--- hint
`if len(wanted) != len(real): return None`
--- hint
In the loop with zip there are two cases: a piece in braces, which you store, and a normal piece, which must be the same.
--- hint
In find_route: `if values is not None: return name, values`.
=== crud | Create, read, update, delete
--- text
Most APIs do four things with a **resource**, such as a task: create, read, update and delete. People call this **CRUD**. The usual form is called REST.

`GET /tasks` gives all, and `GET /tasks/1` gives one. `POST /tasks` creates and answers 201. `PATCH /tasks/1` changes only the fields that you send. `DELETE /tasks/1` removes it and answers 204, which means "done, and there is nothing to show".
--- code
task = {"id": 1, "title": "Read", "done": False}
changes = {"done": True}
print({**task, **changes})
--- prints
{'id': 1, 'title': 'Read', 'done': True}
--- text
The two stars pour a dictionary into a new one. Later values win. But be careful: a caller could also send `{"id": 99}`. Take only the fields that may change.
--- task
Write a class Tasks. create(body) stores {"id", "title", "done"}, with ids from 1 and done False, and returns (201, task). get(id) returns (200, task). update(id, body) changes only title and done, and returns (200, task). delete(id) returns (204, None). An unknown id returns (404, None) in all three.
--- start
class Tasks:
    def __init__(self):
        self.items = {}
        self.next_id = 1

    def create(self, body):
        pass

    def get(self, id):
        pass

    def update(self, id, body):
        pass

    def delete(self, id):
        pass


tasks = Tasks()
print(tasks.create({"title": "Read"}))
--- answer
class Tasks:
    def __init__(self):
        self.items = {}
        self.next_id = 1

    def create(self, body):
        task = {"id": self.next_id, "title": body["title"], "done": False}
        self.items[task["id"]] = task
        self.next_id += 1
        return 201, task

    def get(self, id):
        if id not in self.items:
            return 404, None
        return 200, self.items[id]

    def update(self, id, body):
        if id not in self.items:
            return 404, None
        changes = {name: body[name] for name in ("title", "done") if name in body}
        self.items[id] = {**self.items[id], **changes}
        return 200, self.items[id]

    def delete(self, id):
        if id not in self.items:
            return 404, None
        del self.items[id]
        return 204, None


tasks = Tasks()
print(tasks.create({"title": "Read"}))
--- check create gives new ids
t = Tasks()
a, b = t.create({'title': 'A'}), t.create({'title': 'B'})
return a == (201, {'id': 1, 'title': 'A', 'done': False}) and b[1]['id'] == 2
> Return two values with a comma. Count next_id up.
--- check get finds a task
t = Tasks()
t.create({'title': 'A'})
return t.get(1)[0] == 200 and t.get(1)[1]['title'] == 'A' and t.get(5) == (404, None)
> Check if the id is in self.items.
--- check update changes only what may change
t = Tasks()
t.create({'title': 'A'})
r = t.update(1, {'done': True, 'id': 99, 'admin': True})
return r == (200, {'id': 1, 'title': 'A', 'done': True}) and t.get(1)[1]['done'] is True and t.update(9, {}) == (404, None)
> Take only title and done from the body, and only if they are there.
--- check delete removes it, and ids are never used again
t = Tasks()
t.create({'title': 'A'})
first = t.delete(1)
return first == (204, None) and t.delete(1) == (404, None) and t.create({'title': 'B'})[1]['id'] == 2
> del self.items[id] removes an entry. Do not calculate the id from len.
--- hint
The items are a dictionary from id to task.
--- hint
The three other methods all start with `if id not in self.items: return 404, None`.
--- hint
In update, go through `("title", "done")`, and copy each one that is in the body.
=== errormap | Errors become answers
--- text
Your logic should not know about status numbers. It raises errors with a meaning. One place at the border turns them into answers. Then each rule stands in one place only.
--- code
class NotFound(Exception):
    pass

STATUS = {NotFound: 404, ValueError: 400}

error = NotFound("No such user")
print(STATUS.get(type(error), 500), error)
--- prints
404 No such user
--- text
What about errors that you did not expect? The caller gets a 500 with a plain message. **Never send the real text of it.** It can show table names, paths or keys. Write the details in your log.
--- task
Write respond(action, log). It runs action(). A result gives (200, result). NotFound gives (404, {"error": text}). Forbidden gives (403, {"error": text}). A ValueError gives (400, {"error": text}). Every other Exception gives (500, {"error": "internal error"}), and adds its real text to the list log.
--- start
class NotFound(Exception):
    pass


class Forbidden(Exception):
    pass


def respond(action, log):
    return 200, action()


print(respond(lambda: "fine", []))
--- answer
class NotFound(Exception):
    pass


class Forbidden(Exception):
    pass


STATUS = {NotFound: 404, Forbidden: 403, ValueError: 400}


def respond(action, log):
    try:
        return 200, action()
    except tuple(STATUS) as error:
        return STATUS[type(error)], {"error": str(error)}
    except Exception as error:
        log.append(str(error))
        return 500, {"error": "internal error"}


print(respond(lambda: "fine", []))
--- check A result is a 200
return respond(lambda: {'a': 1}, []) == (200, {'a': 1})
> Keep the first line, and put it into a try.
--- check Known errors have their status
def fail(e):
    def action(): raise e
    return action
return respond(fail(NotFound('No tea')), []) == (404, {'error': 'No tea'}) and respond(fail(Forbidden('Stop')), []) == (403, {'error': 'Stop'}) and respond(fail(ValueError('Bad')), []) == (400, {'error': 'Bad'})
> str(error) gives the text of an error.
--- check Unknown errors show nothing
def action(): raise RuntimeError('password=123')
log = []
return respond(action, log) == (500, {'error': 'internal error'}) and log == ['password=123']
> The last except catches Exception. Its text goes only into the log.
--- check Known errors are not in the log
def action(): raise NotFound('x')
log = []
respond(action, log)
return log == []
> A 404 is normal. Only the unexpected errors go into the log.
--- hint
Several except blocks can follow one try. Python takes the first that fits.
--- hint
`except NotFound as error: return 404, {"error": str(error)}`, and the same for the other two.
--- hint
At the end: `except Exception as error:`, then `log.append(str(error))`, and return the 500.
=== secrets | Keep a secret
--- text
An **API key** is a password for a program. Never write it into the code, because code goes to GitHub, and other people can read it there.
Programs read keys and settings from the **environment**: values that the computer gives to a program when it starts. In Python this is `os.environ`, and it works like a dictionary.
--- code
environ = {"API_KEY": "sk-123456", "DEBUG": "true"}
print(environ["API_KEY"][:3] + "...")
print(environ.get("DEBUG") == "true")
print(int(environ.get("PORT", "8000")))
--- prints
sk-...
True
8000
--- text
`text[:3]` takes the first three letters, and `text[-4:]` takes the last four. This is a **slice**.
All values in the environment are texts, so you must turn them into numbers yourself. If something important is missing, stop at the start with a clear message. This is better than a strange error at night.
--- task
Write load_settings(environ). It returns a dictionary with key (from API_KEY), port (a number from PORT, or 8000) and debug (True only if DEBUG is the text true). Without an API_KEY it raises a RuntimeError. Then write mask(key), which shows only the last 4 characters: mask("sk-123456") gives "...3456".
--- start
def load_settings(environ):
    key = environ.get("API_KEY")
    # Your code


def mask(key):
    pass


print(load_settings({"API_KEY": "sk-123456"}))
--- answer
def load_settings(environ):
    key = environ.get("API_KEY")
    if not key:
        raise RuntimeError("API_KEY is missing. Set it before you start the server.")
    return {
        "key": key,
        "port": int(environ.get("PORT", "8000")),
        "debug": environ.get("DEBUG") == "true",
    }


def mask(key):
    return "..." + key[-4:]


settings = load_settings({"API_KEY": "sk-123456"})
print(mask(settings["key"]))
--- check The settings have good first values
return gives('load_settings({"API_KEY": "k"})', {'key': 'k', 'port': 8000, 'debug': False})
> Return one dictionary with three keys. The port is a number, and debug is True or False.
--- check It reads PORT and DEBUG
return gives('load_settings({"API_KEY": "k", "PORT": "9000", "DEBUG": "true"})', {'key': 'k', 'port': 9000, 'debug': True}) and gives('load_settings({"API_KEY": "k", "DEBUG": "false"})["debug"]', False)
> The text "false" counts as True in Python, because it is not empty. Compare it with "true".
--- check A missing key raises a RuntimeError
return raises('load_settings({})', RuntimeError) and raises('load_settings({"API_KEY": ""})', RuntimeError)
> An empty text is also no key. if not key catches both.
--- check mask hides the key
return gives('mask("sk-123456")', '...3456')
> A slice with a minus counts from the end.
--- hint
Do the missing key first: `if not key: raise RuntimeError("...")`.
--- hint
`int(environ.get("PORT", "8000"))` gives the number, and `environ.get("DEBUG") == "true"` gives True or False.
--- hint
mask is one line: `return "..." + key[-4:]`.
=== decorators | The @ sign
--- text
In web tools such as FastAPI and Flask you see code like `@app.get("/users")` above a function. The `@` line is a **decorator**. Let us see what it does.
In Python, a function is a value, like a number. You can put it into a dictionary, and call it later.
--- code
def hello():
    return "Hi"

actions = {"greet": hello}
print(actions["greet"]())
--- prints
Hi
--- text
A decorator gets the function below it, and can remember it or change it. The one here has a value of its own, so there are two steps: `command("greet")` gives back a function, and that function gets `hello`.
--- code
commands = {}

def command(name):
    def remember(function):
        commands[name] = function
        return function
    return remember

@command("greet")
def hello():
    return "Hi"

print(commands["greet"]())
--- prints
Hi
--- text
A **tuple** such as `("GET", "/users")` can be a key in a dictionary. This is useful for a method and a path together.
--- task
Build a tiny web framework. route(method, path) is a decorator that stores the function in routes under (method, path). call(method, path) runs the stored function and returns (200, result). For an unknown route it returns (404, "not found").
--- start
routes = {}


def route(method, path):
    def remember(function):
        # Store the function.
        return function
    return remember


def call(method, path):
    pass


@route("GET", "/hello")
def hello():
    return "Hello from my own framework"


print(call("GET", "/hello"))
--- answer
routes = {}


def route(method, path):
    def remember(function):
        routes[(method, path)] = function
        return function
    return remember


def call(method, path):
    function = routes.get((method, path))
    if function is None:
        return (404, "not found")
    return (200, function())


@route("GET", "/hello")
def hello():
    return "Hello from my own framework"


print(call("GET", "/hello"))
--- check The route is stored
return ('GET', '/hello') in routes
> Inside remember you know method, path and function.
--- check call runs the function
return gives('call("GET", "/hello")', (200, 'Hello from my own framework'))
> Without parentheses you have the function. With parentheses you run it.
--- check New routes work too
@route('POST', '/hello')
def other():
    return 'made'
return gives('call("POST", "/hello")', (200, 'made')) and gives('call("GET", "/hello")[0]', 200)
> The method is a part of the key, so GET and POST on one path are two routes.
--- check Unknown routes give 404
return gives('call("GET", "/nope")', (404, 'not found'))
> routes.get gives None for a key that is missing.
--- check The function still works alone
return gives('hello()', 'Hello from my own framework')
> remember must return the function.
--- hint
Storing is one line: a dictionary, a key in square brackets, and the function.
--- hint
`routes[(method, path)] = function`
--- hint
In call: `function = routes.get((method, path))`. If it is None, return the 404. If not, return `(200, function())`.
=== middleware | Around every request
--- text
Some things must happen for every request: write a log line, measure the time, check who is there. You do not copy this into each handler. You wrap the handlers. In web tools this wrapper is called **middleware**.
--- code
def polite(handler):
    def wrapped(request):
        response = handler(request)
        response["body"] = "Dear guest: " + response["body"]
        return response
    return wrapped

@polite
def hello(request):
    return {"status": 200, "body": "hi"}

print(hello({})["body"])
--- prints
Dear guest: hi
--- text
A middleware can look at the request before the handler, change the response after it, or answer at once and not call the handler at all.

The order matters. The outer one sees the request first, and the response last.
--- task
Write two middlewares. require_key(handler) answers {"status": 401, "body": "missing key"} without calling the handler, unless request["headers"].get("x-key") is "secret". timed(clock) is a decorator with a value: it calls clock() before and after the handler, and writes the difference to response["headers"]["x-time"] as a text. A response can come without headers.
--- start
def require_key(handler):
    def wrapped(request):
        return handler(request)
    return wrapped


def timed(clock):
    def middleware(handler):
        def wrapped(request):
            return handler(request)
        return wrapped
    return middleware


@require_key
def hello(request):
    return {"status": 200, "body": "hi"}


print(hello({"headers": {}}))
--- answer
def require_key(handler):
    def wrapped(request):
        if request["headers"].get("x-key") != "secret":
            return {"status": 401, "body": "missing key"}
        return handler(request)
    return wrapped


def timed(clock):
    def middleware(handler):
        def wrapped(request):
            start = clock()
            response = handler(request)
            response.setdefault("headers", {})["x-time"] = str(clock() - start)
            return response
        return wrapped
    return middleware


@require_key
def hello(request):
    return {"status": 200, "body": "hi"}


print(hello({"headers": {}}))
--- check Without a key, the handler does not run
calls = []
h = require_key(lambda r: calls.append(1))
return h({'headers': {}}) == {'status': 401, 'body': 'missing key'} and h({'headers': {'x-key': 'no'}})['status'] == 401 and calls == []
> Return the 401 before you call the handler.
--- check With the key, the answer goes through
return hello({'headers': {'x-key': 'secret'}}) == {'status': 200, 'body': 'hi'}
> Compare with "secret". get gives None if the header is missing.
--- check The time is in the headers
times = [10, 13]
h = timed(lambda: times.pop(0))(lambda r: {'status': 200, 'body': ''})
return h({})['headers']['x-time'] == '3'
> Call clock once before the handler and once after it. str makes a text.
--- check Other headers stay
times = [1, 2]
h = timed(lambda: times.pop(0))(lambda r: {'status': 200, 'headers': {'a': 'b'}})
return h({})['headers'] == {'a': 'b', 'x-time': '1'}
> Do not replace the dictionary. setdefault("headers", {}) gives the old one, or a new one.
--- hint
In require_key, add an if above the return.
--- hint
In timed: `start = clock()`, then `response = handler(request)`, and then the difference.
--- hint
`response.setdefault("headers", {})["x-time"] = str(clock() - start)`
=== pagination | Page by page
--- text
Never send a whole table. With a million rows, it would break the server and the browser. Send one page, and say how to get the next.
--- code
items = list(range(1, 8))
page, size = 2, 3
start = (page - 1) * size
print(items[start:start + size])
--- prints
[4, 5, 6]
--- text
The caller chooses the size, but you set a limit. If not, somebody asks for ten million.

How many pages are there? 7 items with 3 on a page need 3 pages. `math.ceil` rounds up.
--- code
import math
print(math.ceil(7 / 3))
--- prints
3
--- task
Write paginate(items, page, size=20). It returns {"items", "page", "pages", "total", "next"}. A size above 100 becomes 100, and a size below 1 becomes 1. A page below 1 becomes 1. pages is at least 1. next is the number of the next page, or None on the last. A page after the end gives no items, and next is None.
--- start
import math


def paginate(items, page, size=20):
    start = (page - 1) * size
    return {"items": items[start:start + size]}


print(paginate(list(range(45)), 3))
--- answer
import math


def paginate(items, page, size=20):
    size = min(100, max(1, size))
    page = max(1, page)
    pages = max(1, math.ceil(len(items) / size))
    start = (page - 1) * size
    return {
        "items": items[start:start + size],
        "page": page,
        "pages": pages,
        "total": len(items),
        "next": page + 1 if page < pages else None,
    }


print(paginate(list(range(45)), 3))
--- check The first page
return paginate(list(range(45)), 1) == {'items': list(range(20)), 'page': 1, 'pages': 3, 'total': 45, 'next': 2}
> Return all five keys.
--- check The last page
r = paginate(list(range(45)), 3)
return r['items'] == [40, 41, 42, 43, 44] and r['next'] is None and paginate(list(range(40)), 2)['next'] is None
> next is None when page is not smaller than pages.
--- check Strange values are repaired
r = paginate(list(range(500)), -3, 100000)
return r['page'] == 1 and len(r['items']) == 100 and len(paginate([1, 2], 1, 0)['items']) == 1
> min(100, max(1, size)) keeps a number between 1 and 100.
--- check Nothing there, and too far
return paginate([], 1) == {'items': [], 'page': 1, 'pages': 1, 'total': 0, 'next': None} and paginate([1], 9)['items'] == [] and paginate([1], 9)['next'] is None
> An empty list still has one page.
--- hint
Repair size and page first, before you calculate anything.
--- hint
`pages = max(1, math.ceil(len(items) / size))`
--- hint
`page + 1 if page < pages else None` is an if in one line.
=== serializers | What leaves the house
--- text
A user in your database has a password hash, a private note and an internal number. A user in your API must not. So never send a database record as it is.

Write a function that **chooses** what goes out. A list of allowed fields is safe. A list of forbidden fields is not: somebody adds a new secret field next year, and forgets the list.
--- code
PUBLIC = ("id", "name")
record = {"id": 1, "name": "Ada", "password_hash": "x"}
print({field: record[field] for field in PUBLIC})
--- prints
{'id': 1, 'name': 'Ada'}
--- text
This is also the place to change the form: dates become text, cents become a price, and names follow the style of the API. The database can change later, and your callers see nothing of it.
--- task
Write user_out(user, viewer_id). Always send id and name. Send email only if the viewer is that user. Send joined as an ISO text from created_at, which is a datetime. Then write order_out(order), which sends id and total. total is a text such as "12.50 EUR", from total_cents and currency.
--- start
from datetime import datetime, timezone


def user_out(user, viewer_id):
    return user


def order_out(order):
    return order


user = {
    "id": 1, "name": "Ada", "email": "ada@example.com", "password_hash": "x9",
    "created_at": datetime(2027, 1, 5, tzinfo=timezone.utc),
}
print(user_out(user, 2))
--- answer
from datetime import datetime, timezone


def user_out(user, viewer_id):
    out = {"id": user["id"], "name": user["name"], "joined": user["created_at"].isoformat()}
    if viewer_id == user["id"]:
        out["email"] = user["email"]
    return out


def order_out(order):
    return {"id": order["id"], "total": f"{order['total_cents'] / 100:.2f} {order['currency']}"}


user = {
    "id": 1, "name": "Ada", "email": "ada@example.com", "password_hash": "x9",
    "created_at": datetime(2027, 1, 5, tzinfo=timezone.utc),
}
print(user_out(user, 2))
--- check A stranger sees only public fields
return user_out(user, 2) == {'id': 1, 'name': 'Ada', 'joined': '2027-01-05T00:00:00+00:00'}
> Build a new dictionary with three fields.
--- check You see your own email
return user_out(user, 1).get('email') == 'ada@example.com' and 'password_hash' not in user_out(user, 1)
> Add the email only if viewer_id is the id of the user.
--- check The record itself does not change
before = dict(user)
user_out(user, 1)
return user == before
> Make a new dictionary. Do not delete fields from the old one.
--- check An order shows a price
return order_out({'id': 4, 'total_cents': 1250, 'currency': 'EUR', 'margin': 9}) == {'id': 4, 'total': '12.50 EUR'} and order_out({'id': 4, 'total_cents': 5, 'currency': 'USD'})['total'] == '0.05 USD'
> f"{value:.2f}" shows two decimals.
--- hint
Start with `out = {"id": user["id"], ...}`, and add the email after it.
--- hint
`user["created_at"].isoformat()` gives the text.
--- hint
`f"{order['total_cents'] / 100:.2f} {order['currency']}"`
=== idempotency | Do not charge twice
--- text
A phone sends "pay 50". The connection breaks before the answer comes. Did it work? The phone does not know, so it tries again. Now you charged twice.

The cure is an **idempotency key**. The caller makes a random name for this one action, and sends the same name with each try. The server remembers the answer for each name, and gives the old answer again.
--- code
import uuid

key = str(uuid.uuid4())
print(len(key))
--- prints
36
--- text
An action is **idempotent** if doing it twice is the same as doing it once. GET and DELETE are like this by nature. POST is not, so it needs help.

One more case: the same key with other data is a mistake of the caller. Answer 409, which means conflict.
--- task
Write a class Payments. It gets charge, a function that really takes the money and returns an id. pay(key, amount) returns (201, {"id": ..., "amount": ...}). The same key and amount returns the first answer again, without a new charge. The same key with another amount returns (409, {"error": "key was used for another payment"}). If charge raises an error, remember nothing, so that the caller can try again.
--- start
class Payments:
    def __init__(self, charge):
        self.charge = charge
        self.done = {}

    def pay(self, key, amount):
        id = self.charge(amount)
        return 201, {"id": id, "amount": amount}


payments = Payments(lambda amount: f"charge-{amount}")
print(payments.pay("k1", 50))
print(payments.pay("k1", 50))
--- answer
class Payments:
    def __init__(self, charge):
        self.charge = charge
        self.done = {}

    def pay(self, key, amount):
        if key in self.done:
            old_amount, answer = self.done[key]
            if old_amount != amount:
                return 409, {"error": "key was used for another payment"}
            return answer
        id = self.charge(amount)
        answer = (201, {"id": id, "amount": amount})
        self.done[key] = (amount, answer)
        return answer


payments = Payments(lambda amount: f"charge-{amount}")
print(payments.pay("k1", 50))
print(payments.pay("k1", 50))
--- check The same key charges once
c = []
p = Payments(lambda a: c.append(a) or len(c))
first, second = p.pay('k', 50), p.pay('k', 50)
return first == second == (201, {'id': 1, 'amount': 50}) and c == [50]
> Look into self.done before you charge.
--- check Another key is another payment
c = []
p = Payments(lambda a: c.append(a) or len(c))
p.pay('a', 50)
return p.pay('b', 50)[1]['id'] == 2
> Store the answer under its key.
--- check The same key with another amount is a conflict
p = Payments(lambda a: 1)
p.pay('a', 50)
return p.pay('a', 60) == (409, {'error': 'key was used for another payment'})
> Store the amount together with the answer, so that you can compare it.
--- check A failed charge can be tried again
state = {'bad': True}
def charge(a):
    if state['bad']: raise RuntimeError('bank is down')
    return 7
p = Payments(charge)
try: p.pay('a', 5)
except RuntimeError: pass
state['bad'] = False
return p.pay('a', 5) == (201, {'id': 7, 'amount': 5})
> Store the answer only after the charge worked.
--- hint
Keep a tuple of amount and answer for each key.
--- hint
At the start: `if key in self.done:`, then take the tuple apart and compare the amounts.
--- hint
At the end: `self.done[key] = (amount, answer)`.
=== etag | Nothing new
--- text
A browser asks for the same data again and again. Mostly nothing changed. So the server gives each version a short name, the **ETag**. The browser sends it back in the header `If-None-Match`. If it is still the same, the server answers **304**: "nothing new, use what you have". The body stays at home.

A good name is a **hash**: a short code that is calculated from the content. A small change gives a completely different code.
--- code
import hashlib

print(hashlib.sha256(b"tea").hexdigest()[:12])
print(hashlib.sha256(b"Tea").hexdigest()[:12])
--- prints
a9f74d1ec36e
017979e82990
--- text
A hash works with bytes, so use `text.encode()`. For JSON, use `json.dumps(data, sort_keys=True)`. Then the order of the keys does not matter.
--- task
Write etag(data), which returns the first 16 signs of the SHA-256 of the sorted JSON, in double quotes: the quotes are a part of the text. Write serve(data, headers), which returns (304, {"ETag": tag}, None) if headers has "If-None-Match" with this tag, or (200, {"ETag": tag}, data) if not.
--- start
import hashlib
import json


def etag(data):
    pass


def serve(data, headers):
    pass


print(serve({"price": 3}, {}))
--- answer
import hashlib
import json


def etag(data):
    text = json.dumps(data, sort_keys=True)
    return '"' + hashlib.sha256(text.encode()).hexdigest()[:16] + '"'


def serve(data, headers):
    tag = etag(data)
    if headers.get("If-None-Match") == tag:
        return 304, {"ETag": tag}, None
    return 200, {"ETag": tag}, data


print(serve({"price": 3}, {}))
--- check The tag has the right form
t = etag({'a': 1})
return len(t) == 18 and t[0] == t[-1] == '"' and t[1:-1] == __import__('hashlib').sha256(b'{"a": 1}').hexdigest()[:16]
> Turn the data into JSON, the JSON into bytes, and take hexdigest()[:16].
--- check The order of the keys does not matter
return etag({'a': 1, 'b': 2}) == etag({'b': 2, 'a': 1}) and etag({'a': 1}) != etag({'a': 2})
> json.dumps has sort_keys=True.
--- check The first request gets the data
s, h, b = serve({'a': 1}, {})
return s == 200 and h == {'ETag': etag({'a': 1})} and b == {'a': 1}
> Always send the tag.
--- check The same version gets a 304
return serve({'a': 1}, {'If-None-Match': etag({'a': 1})}) == (304, {'ETag': etag({'a': 1})}, None) and serve({'a': 2}, {'If-None-Match': etag({'a': 1})})[0] == 200
> Compare the header with the tag of the present data.
--- hint
`hashlib.sha256(text.encode()).hexdigest()[:16]`
--- hint
Put a quote on both sides: `'"' + code + '"'`.
--- hint
In serve, calculate the tag once, and compare it with `headers.get("If-None-Match")`.
=== logging | Leave a trace
--- text
A server runs where you cannot see it. When something breaks at night, the **log** is all that you have. `print` is not enough: you want a level, a time, and the details.

The usual levels are DEBUG, INFO, WARNING and ERROR. Python has the module `logging` for this.
--- code
import logging
import sys

logging.basicConfig(stream=sys.stdout, format="%(levelname)s %(message)s", level=logging.INFO, force=True)
logging.debug("not shown")
logging.info("order created id=%s", 7)
--- prints
INFO order created id=7
--- text
Large systems write each line as JSON, so that a tool can search it. And each request gets an id, which stands in all of its lines. With it, you can follow one request through ten services.

Never log passwords, keys or card numbers. Logs are copied to many places.
--- task
Write a class Log. It gets write (a function for one line), a level, and optional fields: Log(write, level="INFO", **fields). log(level, message, **details) writes one JSON text with level, message, then the fields and the details. Levels below the own level are skipped. The value of each key in SECRET becomes "***". bind(**fields) returns a new Log with extra fields.
--- start
import json

LEVELS = ["DEBUG", "INFO", "WARNING", "ERROR"]
SECRET = {"password", "token", "api_key"}


class Log:
    def __init__(self, write, level="INFO", **fields):
        self.write = write
        self.level = level
        self.fields = fields

    def log(self, level, message, **details):
        pass

    def bind(self, **fields):
        pass


log = Log(print, service="shop")
log.log("INFO", "started", port=8000)
--- answer
import json

LEVELS = ["DEBUG", "INFO", "WARNING", "ERROR"]
SECRET = {"password", "token", "api_key"}


class Log:
    def __init__(self, write, level="INFO", **fields):
        self.write = write
        self.level = level
        self.fields = fields

    def log(self, level, message, **details):
        if LEVELS.index(level) < LEVELS.index(self.level):
            return
        record = {"level": level, "message": message}
        for name, value in {**self.fields, **details}.items():
            record[name] = "***" if name in SECRET else value
        self.write(json.dumps(record))

    def bind(self, **fields):
        return Log(self.write, self.level, **{**self.fields, **fields})


log = Log(print, service="shop")
log.log("INFO", "started", port=8000)
--- check A line is JSON with all fields
w = []
Log(w.append, service='shop').log('INFO', 'started', port=8000)
return [json.loads(x) for x in w] == [{'level': 'INFO', 'message': 'started', 'service': 'shop', 'port': 8000}]
> Build one dictionary, and write json.dumps of it.
--- check Low levels are skipped
w = []
l = Log(w.append, level='WARNING')
for x in LEVELS: l.log(x, x)
return [json.loads(x)['level'] for x in w] == ['WARNING', 'ERROR']
> LEVELS.index(level) gives a number that you can compare.
--- check Secrets are hidden
w = []
Log(w.append).log('INFO', 'login', user='ada', password='1234')
return json.loads(w[0])['password'] == '***' and '1234' not in w[0] and json.loads(w[0])['user'] == 'ada'
> Look at each name before you copy the value.
--- check bind adds fields to a new log
w = []
a = Log(w.append, level='ERROR', service='shop')
b = a.bind(request_id='r1')
b.log('ERROR', 'x')
a.log('ERROR', 'y')
b.log('INFO', 'z')
return len(w) == 2 and json.loads(w[0])['request_id'] == 'r1' and json.loads(w[0])['service'] == 'shop' and 'request_id' not in json.loads(w[1])
> The old log must not change. The new one keeps write and level.
--- hint
First the level: `if LEVELS.index(level) < LEVELS.index(self.level): return`.
--- hint
`{**self.fields, **details}` joins the two dictionaries.
--- hint
bind is one line: `return Log(self.write, self.level, **{**self.fields, **fields})`.
"""#)
}
