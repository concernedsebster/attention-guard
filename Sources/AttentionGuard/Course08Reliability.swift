extension Course {
    static let reliability = chapter("Reliable systems", #"""
=== async | Wait for many at once
--- text
A database or an AI model needs time to answer. If you ask ten things one after the other, you wait ten times. Most of that time, your program does nothing.
**async** lets Python do other work while it waits. `async def` makes a function that can wait, and `await` marks the place where it does.
--- code
import asyncio

async def ask(question):
    await asyncio.sleep(0.1)  # Plays the slow network.
    return question.upper()

async def main():
    answers = await asyncio.gather(ask("a"), ask("b"), ask("c"))
    print(answers)

asyncio.run(main())
--- prints
['A', 'B', 'C']
--- text
`gather` starts all of them and waits until the last one is done. The answers keep the order of the questions. Here, three waits of 0.1 seconds take 0.1 seconds together.
With a list, use one star: `gather(*calls)` unpacks it.
A service allows only some calls at the same time. A **semaphore** is a doorman: `async with door:` lets only so many in.
--- task
Write ask_all(ask, questions, limit). It asks all questions at the same time, but never more than limit at once, and returns the answers in the order of the questions. The function ask is async. Make the doorman with asyncio.Semaphore(limit).
--- start
import asyncio


async def ask(question):
    await asyncio.sleep(0.05)
    return f"Answer to {question}"


async def ask_all(ask, questions, limit):
    door = asyncio.Semaphore(limit)

    async def one(question):
        # Go through the door, then ask.
        pass

    # Start one(...) for each question, and wait for all.


print(asyncio.run(ask_all(ask, ["a", "b", "c"], 2)))
--- answer
import asyncio


async def ask(question):
    await asyncio.sleep(0.05)
    return f"Answer to {question}"


async def ask_all(ask, questions, limit):
    door = asyncio.Semaphore(limit)

    async def one(question):
        async with door:
            return await ask(question)

    return await asyncio.gather(*[one(question) for question in questions])


print(asyncio.run(ask_all(ask, ["a", "b", "c"], 2)))
--- check All answers come back in order
async def f(q):
    await asyncio.sleep(0.03 if q == 1 else 0.001)
    return q * 10
return asyncio.run(ask_all(f, [1, 2, 3], 3)) == [10, 20, 30]
> Return the result of gather, with await before it.
--- check They run at the same time
now, most = [0], [0]
async def f(q):
    now[0] += 1
    most[0] = max(most[0], now[0])
    await asyncio.sleep(0.02)
    now[0] -= 1
asyncio.run(ask_all(f, list(range(6)), 6))
return most[0] == 6
> Do not await in a loop, because that is one after the other. Build a list of calls, and give it to gather.
--- check Never more than the limit
now, most = [0], [0]
async def f(q):
    now[0] += 1
    most[0] = max(most[0], now[0])
    await asyncio.sleep(0.01)
    now[0] -= 1
asyncio.run(ask_all(f, list(range(6)), 2))
return most[0] == 2
> The await ask(question) must stand inside async with door.
--- hint
In one: `async with door:` and inside it `return await ask(question)`.
--- hint
`[one(question) for question in questions]` makes a list of calls that did not start yet.
--- hint
The last line is `return await asyncio.gather(*[one(question) for question in questions])`.
=== retries | Try again, politely
--- text
Services on a network are busy sometimes. This is true for payments, for mail, and very much for AI models. A call can fail with status 429 (too many requests), or with a number of 500 and above (a problem on their side). Often it works a moment later.
So you try again, but you wait longer each time: 1 second, 2, 4, 8. This is **exponential backoff**. It gives the service time to recover.
--- code
for attempt in range(4):
    print(attempt, 2 ** attempt)
--- prints
0 1
1 2
2 4
3 8
--- text
`range(4)` counts from 0 to 3, and `2 ** attempt` is 2 to the power of attempt.
Do not repeat every error. A status of 400 means that your request is wrong, and it will be wrong again. An exception can carry such a number with it, as `ServiceError` does in the code.
`raise` alone, inside an `except`, passes the same problem on.
--- task
Write call_with_retry(call, wait, attempts=4). It returns call(). If that raises a ServiceError with status 429 or 500 and above, run wait(1), then wait(2), wait(4) and so on, and try again. Raise other errors at once, and raise the last error when no attempts are left. Do not wait after the last one.
--- start
class ServiceError(Exception):
    def __init__(self, status):
        super().__init__(f"The service answered {status}")
        self.status = status


def call_with_retry(call, wait, attempts=4):
    for attempt in range(attempts):
        # Try the call. Decide what to do with a ServiceError.
        return call()
--- answer
class ServiceError(Exception):
    def __init__(self, status):
        super().__init__(f"The service answered {status}")
        self.status = status


def call_with_retry(call, wait, attempts=4):
    for attempt in range(attempts):
        try:
            return call()
        except ServiceError as error:
            can_retry = error.status == 429 or error.status >= 500
            is_last = attempt == attempts - 1
            if not can_retry or is_last:
                raise
            wait(2 ** attempt)
--- check A good call needs no wait
waits = []
return call_with_retry(lambda: 'ok', waits.append) == 'ok' and waits == []
> Return the result of call() at once.
--- check It tries again after 429 and 500
waits, answers = [], [429, 503, 'ok']
def call():
    a = answers.pop(0)
    if a != 'ok': raise ServiceError(a)
    return a
return call_with_retry(call, waits.append) == 'ok' and waits == [1, 2]
> Put return call() into a try, and wait in the except. The waits must be 1 and then 2.
--- check It gives up after the last attempt
waits, count = [], []
def call():
    count.append(1)
    raise ServiceError(500)
try:
    call_with_retry(call, waits.append)
except ServiceError:
    return len(count) == 4 and waits == [1, 2, 4]
return False
> The last attempt has the number attempts - 1. Raise there, and do not wait.
--- check A bad request is not repeated
waits, count = [], []
def call():
    count.append(1)
    raise ServiceError(400)
try:
    call_with_retry(call, waits.append)
except ServiceError as error:
    return error.status == 400 and len(count) == 1 and waits == []
return False
> Look at error.status before you decide to wait.
--- hint
The shape is `try:`, `return call()`, `except ServiceError as error:`.
--- hint
In the except, first decide if you must give up: a status that you do not repeat, or `attempt == attempts - 1`. Then write `raise`.
--- hint
If you did not raise, the last line is `wait(2 ** attempt)`. The loop then tries again.
=== timeouts | Do not wait forever
--- text
A service that is down is bad. A service that never answers is worse, because your requests pile up behind it until your server falls too. So **every call over a network needs a time limit**.
--- code
import asyncio

async def slow():
    await asyncio.sleep(1)
    return "done"

async def main():
    try:
        print(await asyncio.wait_for(slow(), timeout=0.05))
    except asyncio.TimeoutError:
        print("too slow")

asyncio.run(main())
--- prints
too slow
--- text
What then? Often an old or simple answer is better than none. This is a **fallback**. A page without recommendations is fine. A page that does not load is not.

`gather(..., return_exceptions=True)` gives you the errors as results, so that one failure does not take the others down.
--- task
A page needs three parts at the same time. Write load_page(parts, limit). parts is a dictionary from name to (function, fallback), and each function is async. Start all of them together. Each has limit seconds. A part that is too slow, or that raises an Exception, gets its fallback. Return a dictionary from name to result.
--- start
import asyncio


async def load_page(parts, limit):
    result = {}
    for name, (function, fallback) in parts.items():
        result[name] = await function()
    return result


async def user():
    return "Ada"


async def ads():
    await asyncio.sleep(0.3)
    return "Buy tea"


print(asyncio.run(load_page({"user": (user, None), "ads": (ads, "")}, 0.05)))
--- answer
import asyncio


async def load_page(parts, limit):
    async def one(function, fallback):
        try:
            return await asyncio.wait_for(function(), timeout=limit)
        except Exception:
            return fallback

    values = await asyncio.gather(*[one(function, fallback) for function, fallback in parts.values()])
    return dict(zip(parts, values))


async def user():
    return "Ada"


async def ads():
    await asyncio.sleep(0.3)
    return "Buy tea"


print(asyncio.run(load_page({"user": (user, None), "ads": (ads, "")}, 0.05)))
--- check Good parts come through
async def a(): return 1
async def b(): return 2
return asyncio.run(load_page({'a': (a, 0), 'b': (b, 0)}, 0.5)) == {'a': 1, 'b': 2}
> zip(parts, values) puts the names and the results together again.
--- check A slow part gets its fallback
async def a(): await asyncio.sleep(0.5)
return asyncio.run(load_page({'a': (a, 'old')}, 0.02)) == {'a': 'old'}
> asyncio.wait_for(function(), timeout=limit) stops the wait.
--- check A broken part does not hurt the others
async def a(): raise RuntimeError('x')
async def b(): return 2
return asyncio.run(load_page({'a': (a, None), 'b': (b, 0)}, 0.5)) == {'a': None, 'b': 2}
> Put the try into the function for one part.
--- check They run together
import time
async def a(): await asyncio.sleep(0.05)
t = time.perf_counter()
asyncio.run(load_page({n: (a, 0) for n in range(8)}, 1))
return time.perf_counter() - t < 0.25
> An await in a loop waits for one after the other. Use gather.
--- hint
Write an inner function `async def one(function, fallback):` with try and except.
--- hint
In it: `return await asyncio.wait_for(function(), timeout=limit)`, and `except Exception: return fallback`.
--- hint
`values = await asyncio.gather(*[one(f, b) for f, b in parts.values()])`, and then `dict(zip(parts, values))`.
=== ttlcache | Remember for a while
--- text
A cache for data that changes needs an end for each entry. This is the **TTL**, the time to live. A price can be 60 seconds old. A bank balance cannot.

The famous joke says that there are two hard things in programming: naming things, and knowing when a cache is wrong. So when you change the data, remove its entry at once.
--- code
store = {"tea": (3, 100)}  # value, end
value, end = store["tea"]
for now in (99, 100):
    print(now, value if now < end else "load again")
--- prints
99 3
100 load again
--- text
A cache must also have a largest size, or it eats all memory. A simple rule is to drop the entry that nobody used for the longest time: **LRU**, least recently used. A Python dictionary keeps the order in which you added things, so the oldest is at the front.
--- code
box = {"a": 1, "b": 2}
box["a"] = box.pop("a")
print(list(box))
print(next(iter(box)))
--- prints
['b', 'a']
b
--- text
Large systems keep the cache in **Redis**, so that all servers share it. The ideas are the same.
--- task
Write a class Cache(size, ttl, clock). get(key, load) returns the value. If it is not there, or too old, it calls load(), stores the result for ttl seconds, and returns it. When there are more than size entries, drop the one that was used the longest time ago. Each get counts as a use. forget(key) removes an entry.
--- start
class Cache:
    def __init__(self, size, ttl, clock):
        self.size = size
        self.ttl = ttl
        self.clock = clock
        self.items = {}

    def get(self, key, load):
        return load()

    def forget(self, key):
        pass


cache = Cache(2, 60, lambda: 0)
print(cache.get("tea", lambda: 3))
--- answer
class Cache:
    def __init__(self, size, ttl, clock):
        self.size = size
        self.ttl = ttl
        self.clock = clock
        self.items = {}

    def get(self, key, load):
        value, end = self.items.pop(key, (None, None))
        if end is None or self.clock() >= end:
            value, end = load(), self.clock() + self.ttl
        self.items[key] = (value, end)
        if len(self.items) > self.size:
            del self.items[next(iter(self.items))]
        return value

    def forget(self, key):
        self.items.pop(key, None)


cache = Cache(2, 60, lambda: 0)
print(cache.get("tea", lambda: 3))
--- check It loads only once
n = []
c = Cache(2, 60, lambda: 0)
f = lambda: n.append(1) or None
c.get('a', f), c.get('a', f)
return n == [1]
> Look into self.items first. A value can also be None, so do not ask if the value is empty.
--- check After the ttl it loads again
now, n = [0], [0]
def f():
    n[0] += 1
    return n[0]
c = Cache(2, 60, lambda: now[0])
a = c.get('a', f)
now[0] = 59
b = c.get('a', f)
now[0] = 60
return (a, b, c.get('a', f)) == (1, 1, 2)
> Store the end time, and compare it with the clock. A use does not make the entry live longer.
--- check The one that was not used goes first
n = []
c = Cache(2, 60, lambda: 0)
for k in ['a', 'b', 'a', 'c', 'a', 'b']: c.get(k, lambda k=k: n.append(k))
return n == ['a', 'b', 'c', 'b']
> With each get, take the entry out and put it in again. Then the oldest is at the front.
--- check forget removes an entry
n = []
c = Cache(2, 60, lambda: 0)
c.forget('nothing')
c.get('a', lambda: n.append(1))
c.forget('a')
c.get('a', lambda: n.append(1))
return len(n) == 2
> pop(key, None) raises nothing for a missing key.
--- hint
Take the entry out at the start: `value, end = self.items.pop(key, (None, None))`.
--- hint
If end is None or over, load it, and calculate a new end. Then store the tuple again in both cases.
--- hint
`if len(self.items) > self.size: del self.items[next(iter(self.items))]`
=== worker | Do it later
--- text
A person signs up. Must they wait until the welcome mail is sent? No. Store a **job**, answer at once, and let another program, the **worker**, do the work.

A worker can crash in the middle of a job. So it does not delete the job when it takes it. It marks the job as taken for some time. If the worker does not say "done" before that time ends, another one gets the job. So a job can run twice, and must be safe to run twice. You know the word: idempotent.
--- code
job = {"id": 1, "tries": 0, "visible_at": 0}
now, limit = 10, 30
if job["visible_at"] <= now:
    job["visible_at"] = now + limit
    job["tries"] += 1
print(job)
--- prints
{'id': 1, 'tries': 1, 'visible_at': 40}
--- text
Some jobs fail each time, because their data is broken. After a few tries, put them into a separate list, the **dead letter queue**, and look at them yourself. If not, they block the worker forever.
--- task
Write a class Queue(clock, limit=30, tries=3). add(data) stores a job and returns its id, from 1. take() returns the oldest visible job as (id, data), and hides it for limit seconds, or returns None. done(id) removes it. A job that was already taken tries times, and is visible again, goes to the list dead as its data, and is not given out.
--- start
class Queue:
    def __init__(self, clock, limit=30, tries=3):
        self.clock = clock
        self.limit = limit
        self.tries = tries
        self.jobs = {}
        self.dead = []
        self.next_id = 1

    def add(self, data):
        pass

    def take(self):
        pass

    def done(self, id):
        pass


queue = Queue(lambda: 0)
queue.add("send mail")
print(queue.take())
--- answer
class Queue:
    def __init__(self, clock, limit=30, tries=3):
        self.clock = clock
        self.limit = limit
        self.tries = tries
        self.jobs = {}
        self.dead = []
        self.next_id = 1

    def add(self, data):
        id = self.next_id
        self.jobs[id] = {"data": data, "tries": 0, "visible_at": self.clock()}
        self.next_id += 1
        return id

    def take(self):
        now = self.clock()
        for id, job in list(self.jobs.items()):
            if job["visible_at"] > now:
                continue
            if job["tries"] >= self.tries:
                self.dead.append(job["data"])
                del self.jobs[id]
                continue
            job["tries"] += 1
            job["visible_at"] = now + self.limit
            return id, job["data"]
        return None

    def done(self, id):
        self.jobs.pop(id, None)


queue = Queue(lambda: 0)
queue.add("send mail")
print(queue.take())
--- check Jobs come in order, and only once
q = Queue(lambda: 0)
ids = [q.add('a'), q.add('b')]
return ids == [1, 2] and [q.take(), q.take(), q.take()] == [(1, 'a'), (2, 'b'), None]
> A job that was taken has visible_at in the future.
--- check A finished job does not come back
now = [0]
q = Queue(lambda: now[0])
q.add('a')
q.done(q.take()[0])
now[0] = 100
q.done(1)
return q.take() is None
> done removes the job. A second done must not raise.
--- check A lost job comes back
now = [0]
q = Queue(lambda: now[0])
q.add('a')
q.take()
now[0] = 29
hidden = q.take()
now[0] = 30
return hidden is None and q.take() == (1, 'a')
> The job is visible again when visible_at <= now.
--- check A broken job goes to the dead letters
now = [0]
q = Queue(lambda: now[0], tries=2)
q.add('bad'), q.add('good')
first = q.take()
q.done(2) if False else None
now[0] = 30
second = q.take()
now[0] = 60
third = q.take()
return first == second == (1, 'bad') and third == (2, 'good') and q.dead == ['bad']
> Before you give a job out, look at its tries. If there were enough, move it to dead, and go on with the next job.
--- hint
Keep a dictionary for each job: data, tries and visible_at.
--- hint
In take, go through `list(self.jobs.items())`. `continue` skips a job that is hidden.
--- hint
If `job["tries"] >= self.tries`, append its data to dead, delete it, and continue. If not, count the try, hide it, and return it.
=== producers | A team of workers
--- text
In one program, an `asyncio.Queue` connects those who make work with those who do it. `put` waits when the queue is full. So a fast producer cannot flood the memory. This is **backpressure**.
--- code
import asyncio

async def main():
    queue = asyncio.Queue(maxsize=2)

    async def worker():
        while True:
            job = await queue.get()
            print("did", job)
            queue.task_done()

    task = asyncio.create_task(worker())
    for job in "abc":
        await queue.put(job)
    await queue.join()
    task.cancel()

asyncio.run(main())
--- prints
did a
did b
did c
--- text
`create_task` starts a coroutine in the background. `join` waits until each job is marked with `task_done`. After that, the workers wait for work that never comes, so you cancel them.

If a job raises, the worker ends, and `join` waits forever. So catch errors inside of the worker.
--- task
Write process(jobs, handle, workers). It runs the async function handle(job) for each job, with that many workers and a queue of at most workers entries. Return (results, errors). results is a dictionary from job to result, and errors is a dictionary from job to the text of the error. jobs can be a generator. At the end, no worker may be left.
--- start
import asyncio


async def process(jobs, handle, workers):
    results, errors = {}, {}
    for job in jobs:
        results[job] = await handle(job)
    return results, errors


async def double(number):
    await asyncio.sleep(0.01)
    return number * 2


print(asyncio.run(process([1, 2, 3], double, 2)))
--- answer
import asyncio


async def process(jobs, handle, workers):
    results, errors = {}, {}
    queue = asyncio.Queue(maxsize=workers)

    async def worker():
        while True:
            job = await queue.get()
            try:
                results[job] = await handle(job)
            except Exception as error:
                errors[job] = str(error)
            finally:
                queue.task_done()

    tasks = [asyncio.create_task(worker()) for _ in range(workers)]
    for job in jobs:
        await queue.put(job)
    await queue.join()
    for task in tasks:
        task.cancel()
    await asyncio.gather(*tasks, return_exceptions=True)
    return results, errors


async def double(number):
    await asyncio.sleep(0.01)
    return number * 2


print(asyncio.run(process([1, 2, 3], double, 2)))
--- check All jobs are done
async def h(n): return n * 2
return asyncio.run(process([1, 2, 3], h, 2)) == ({1: 2, 2: 4, 3: 6}, {}) and asyncio.run(process([], h, 2)) == ({}, {})
> Each worker takes a job, does it, and writes the result.
--- check An error does not stop the others
async def h(n):
    if n == 2: raise ValueError('bad 2')
    return n
return asyncio.run(asyncio.wait_for(process([1, 2, 3, 4], h, 1), 1)) == ({1: 1, 3: 3, 4: 4}, {2: 'bad 2'})
> Catch the error in the worker, and call task_done in a finally.
--- check The right number works at the same time
now, most = [0], [0]
async def h(n):
    now[0] += 1
    most[0] = max(most[0], now[0])
    await asyncio.sleep(0.005)
    now[0] -= 1
asyncio.run(process(list(range(9)), h, 3))
return most[0] == 3
> Start as many workers as asked, with create_task.
--- check It does not read all jobs at once
read, finished = [0], [0]
gap = [0]
def jobs():
    for n in range(20):
        read[0] += 1
        gap[0] = max(gap[0], read[0] - finished[0])
        yield n
async def h(n):
    await asyncio.sleep(0.001)
    finished[0] += 1
asyncio.run(process(jobs(), h, 2))
return finished[0] == 20 and gap[0] <= 6
> Give the queue a maxsize. Then put waits.
--- check No worker is left
async def h(n): return n
async def main():
    await process([1], h, 3)
    await asyncio.sleep(0)
    return len(asyncio.all_tasks())
return asyncio.run(main()) == 1
> Cancel each task after join.
--- hint
The shape is the example in the lesson, with a list of workers.
--- hint
In the worker: `try:` store the result, `except Exception as error:` store `str(error)`, `finally:` call `queue.task_done()`.
--- hint
At the end: cancel all tasks, and `await asyncio.gather(*tasks, return_exceptions=True)`.
=== locks | Two hands, one cookie
--- text
Two threads read the count 5. Both add one. Both write 6. One visit is lost. This is a **race condition**. It happens only sometimes, and so it is one of the hardest bugs to find.

`count += 1` looks like one step, but it is three: read, add, write. A **lock** makes sure that only one can be inside.
--- code
import threading

lock = threading.Lock()
count = 0

def visit():
    global count
    with lock:
        count += 1

threads = [threading.Thread(target=visit) for _ in range(10)]
for thread in threads:
    thread.start()
for thread in threads:
    thread.join()
print(count)
--- prints
10
--- text
`global` lets a function change a variable outside of it. Keep the locked part as short as you can, because everybody else waits.

A lock works inside of one program only. With several servers, let the database do it, as in `UPDATE ... SET count = count + 1`.
--- task
Tickets can be sold twice, because buy looks first and takes later. Repair it with a lock. Each seat goes to one person only, and buy returns True or False. Then repair stats, which must return the number of sold seats and the names from the same moment. Do not remove the call of self.pause(). It plays a slow database.
--- start
import threading
import time


class Tickets:
    def __init__(self, seats):
        self.free = set(seats)
        self.sold = {}

    def pause(self):
        time.sleep(0.002)

    def buy(self, seat, name):
        if seat in self.free:
            self.pause()
            self.free.discard(seat)
            self.sold[seat] = name
            return True
        return False

    def stats(self):
        count = len(self.sold)
        self.pause()
        return count, sorted(self.sold.values())


tickets = Tickets(["A1"])
print(tickets.buy("A1", "ada"), tickets.buy("A1", "bo"))
--- answer
import threading
import time


class Tickets:
    def __init__(self, seats):
        self.free = set(seats)
        self.sold = {}
        self.lock = threading.Lock()

    def pause(self):
        time.sleep(0.002)

    def buy(self, seat, name):
        with self.lock:
            if seat in self.free:
                self.pause()
                self.free.discard(seat)
                self.sold[seat] = name
                return True
            return False

    def stats(self):
        with self.lock:
            count = len(self.sold)
            self.pause()
            return count, sorted(self.sold.values())


tickets = Tickets(["A1"])
print(tickets.buy("A1", "ada"), tickets.buy("A1", "bo"))
--- check One buyer after the other works
t = Tickets(['A1'])
return [t.buy('A1', 'a'), t.buy('A1', 'b'), t.buy('Z9', 'c')] == [True, False, False] and t.stats() == (1, ['a'])
> The normal case must still work.
--- check Many buyers at once get one seat
t, wins = Tickets(['A1']), []
ts = [threading.Thread(target=lambda n=n: wins.append(t.buy('A1', str(n)))) for n in range(12)]
[x.start() for x in ts], [x.join() for x in ts]
return wins.count(True) == 1 and len(wins) == 12
> The question and the change must be in the same locked block.
--- check stats fit together
t, bad = Tickets([str(n) for n in range(15)]), []
ts = [threading.Thread(target=lambda n=n: t.buy(str(n), str(n))) for n in range(15)]
def look():
    for _ in range(8):
        c, names = t.stats()
        if c != len(names): bad.append(1)
s = threading.Thread(target=look)
[x.start() for x in ts + [s]], [x.join() for x in ts + [s]]
return bad == [] and '.pause()' in code.split('def stats')[1]
> stats needs the same lock.
--- hint
Make one lock in `__init__`: `self.lock = threading.Lock()`.
--- hint
Put the whole content of buy into `with self.lock:`.
--- hint
Do the same in stats. It must be the same lock, and not a new one.
=== events | Tell whoever cares
--- text
An order is paid. Now send a mail, change the stock, and tell the warehouse. If the order code calls all three, it knows too much, and grows with each wish.

Turn it around: the order code says "this happened". Others listen. This is **publish and subscribe**, or pub/sub.
--- code
listeners = {}

def on(event, function):
    listeners.setdefault(event, []).append(function)

def emit(event, data):
    for function in listeners.get(event, []):
        function(data)

on("paid", lambda order: print("mail for", order))
on("paid", lambda order: print("pack", order))
emit("paid", 7)
--- prints
mail for 7
pack 7
--- text
A listener that fails must not stop the others. And there is a deeper trap: you save the order, and then the server dies before it tells anybody. The cure is an **outbox**: write the event into the same database, in the same transaction as the order. A worker sends it later.
--- task
Write a class Bus. on(event) is a decorator that adds a listener. emit(event, data) calls all listeners in order, and returns a list with the errors that they raised. The event "*" listens to everything, and its listeners get called last. Then write pay(db, bus_name, order_id), which sets the order to paid and adds (bus_name, order_id) to the table outbox, in one transaction. If the order does not exist, raise a KeyError, and store nothing.
--- start
import sqlite3


class Bus:
    def __init__(self):
        self.listeners = {}

    def on(self, event):
        pass

    def emit(self, event, data):
        pass


def pay(db, bus_name, order_id):
    pass


def example():
    db = sqlite3.connect(":memory:")
    db.executescript("""
    CREATE TABLE orders (id INTEGER PRIMARY KEY, status TEXT);
    CREATE TABLE outbox (event TEXT, order_id INTEGER);
    INSERT INTO orders VALUES (1, 'new');
    """)
    return db
--- answer
import sqlite3


class Bus:
    def __init__(self):
        self.listeners = {}

    def on(self, event):
        def remember(function):
            self.listeners.setdefault(event, []).append(function)
            return function
        return remember

    def emit(self, event, data):
        errors = []
        for function in self.listeners.get(event, []) + self.listeners.get("*", []):
            try:
                function(data)
            except Exception as error:
                errors.append(error)
        return errors


def pay(db, bus_name, order_id):
    with db:
        changed = db.execute("UPDATE orders SET status = 'paid' WHERE id = ?", (order_id,))
        if changed.rowcount == 0:
            raise KeyError(order_id)
        db.execute("INSERT INTO outbox VALUES (?, ?)", (bus_name, order_id))


def example():
    db = sqlite3.connect(":memory:")
    db.executescript("""
    CREATE TABLE orders (id INTEGER PRIMARY KEY, status TEXT);
    CREATE TABLE outbox (event TEXT, order_id INTEGER);
    INSERT INTO orders VALUES (1, 'new');
    """)
    return db
--- check Listeners hear their event
b, got = Bus(), []
@b.on('paid')
def one(d): got.append(('one', d))
@b.on('paid')
def two(d): got.append(('two', d))
r = b.emit('paid', 7)
b.emit('other', 8)
return r == [] and got == [('one', 7), ('two', 7)] and callable(one)
> on must return a function that stores the listener and gives it back.
--- check The star hears everything, last
b, got = Bus(), []
b.on('*')(lambda d: got.append('star'))
b.on('a')(lambda d: got.append('a'))
b.emit('a', 1), b.emit('zzz', 1)
return got == ['a', 'star', 'star']
> Add the list for "*" after the list for the event.
--- check One failure does not stop the rest
b, got = Bus(), []
def bad(d): raise ValueError('x')
b.on('a')(bad)
b.on('a')(got.append)
r = b.emit('a', 5)
return got == [5] and len(r) == 1 and isinstance(r[0], ValueError)
> Put the try around each call, and not around the loop.
--- check The order and the outbox go together
d = example()
pay(d, 'paid', 1)
d.rollback()
try: pay(d, 'paid', 99)
except KeyError: pass
else: return False
return d.execute('SELECT status FROM orders').fetchall() == [('paid',)] and d.execute('SELECT * FROM outbox').fetchall() == [('paid', 1)]
> Use with db: around both statements, and look at rowcount.
--- hint
You know the shape of on from the lesson about the @ sign.
--- hint
`for function in self.listeners.get(event, []) + self.listeners.get("*", []):`
--- hint
In pay: `with db:`, then the UPDATE, then raise if rowcount is 0, then the INSERT.
=== breaker | Leave it alone for a while
--- text
A service is down. Your server still calls it for each request, and waits each time. This makes you slow, and it stops the other side from recovering.

A **circuit breaker** works like the fuse in your house. After some failures in a row it opens, and calls fail at once. After a pause, it lets one call through as a test. If that works, everything is normal again.
--- code
state = {"failures": 3, "opened_at": 100}
for now in (105, 131):
    print("test it" if now - state["opened_at"] >= 30 else "fail at once")
--- prints
fail at once
test it
--- text
Retries, timeouts and breakers belong together. The timeout ends a slow call, the retry helps with a short problem, and the breaker helps with a long one.
--- task
Write a class Breaker(limit, pause, clock). call(function) runs the function and returns its result. After limit failures in a row, it is open: call raises Open at once, without running the function. After pause seconds, one call is a test. If it works, the count starts at 0. If it fails, it is open again for the whole pause. The error of the function itself always goes to the caller.
--- start
class Open(Exception):
    pass


class Breaker:
    def __init__(self, limit, pause, clock):
        self.limit = limit
        self.pause = pause
        self.clock = clock
        self.failures = 0
        self.opened_at = None

    def call(self, function):
        return function()


breaker = Breaker(2, 30, lambda: 0)
print(breaker.call(lambda: "fine"))
--- answer
class Open(Exception):
    pass


class Breaker:
    def __init__(self, limit, pause, clock):
        self.limit = limit
        self.pause = pause
        self.clock = clock
        self.failures = 0
        self.opened_at = None

    def call(self, function):
        if self.opened_at is not None and self.clock() - self.opened_at < self.pause:
            raise Open("The service is resting")
        try:
            result = function()
        except Exception:
            self.failures += 1
            if self.failures >= self.limit:
                self.opened_at = self.clock()
            raise
        self.failures = 0
        self.opened_at = None
        return result


breaker = Breaker(2, 30, lambda: 0)
print(breaker.call(lambda: "fine"))
--- check It opens after the limit
def bad(): n.append(1); raise ValueError('x')
n, seen, b = [], [], Breaker(2, 30, lambda: 0)
for _ in range(4):
    try: b.call(bad)
    except Exception as e: seen.append(type(e).__name__)
return seen == ['ValueError', 'ValueError', 'Open', 'Open'] and len(n) == 2
> Count the failures. When there are enough, store the time in opened_at.
--- check A success starts the count again
def bad(): raise ValueError('x')
b, seen = Breaker(2, 30, lambda: 0), []
for f in [bad, lambda: 1, bad, lambda: 2]:
    try: seen.append(b.call(f))
    except ValueError: seen.append('E')
return seen == ['E', 1, 'E', 2]
> Only failures in a row count. Set failures to 0 after a success.
--- check After the pause it tests, and closes
def bad(): raise ValueError('x')
now = [0]
b = Breaker(1, 30, lambda: now[0])
try: b.call(bad)
except ValueError: pass
now[0] = 30
first = b.call(lambda: 'ok')
try: b.call(bad)
except ValueError: pass
return first == 'ok' and raises('1/0', ZeroDivisionError) and b.opened_at == 30
> After a good test, opened_at goes back to None.
--- check A failed test opens it again
def bad(): raise ValueError('x')
now, seen = [0], []
b = Breaker(3, 30, lambda: now[0])
for t in [0, 0, 0, 30, 31, 59, 60]:
    now[0] = t
    try: b.call(bad)
    except Exception as e: seen.append(type(e).__name__[0])
return ''.join(seen) == 'VVVVOOV'
> After the pause, one single failure is enough, because the count is still at the limit. Store the new time.
--- hint
At the start, ask if it is open, and if the pause is not over: `self.clock() - self.opened_at < self.pause`.
--- hint
Run the function in a try. In the except, count, maybe open, and then write `raise` alone.
--- hint
After a success, set both failures and opened_at back.
=== metrics | How slow is slow?
--- text
"The average answer takes 80 ms." That sounds good, but it hides that one of twenty people waits 5 seconds. So engineers look at **percentiles**. p50 is the value in the middle. p95 is the value that 95 of 100 requests do not exceed.
--- code
times = [10] * 19 + [5000]
print(sum(times) / len(times))
print(sorted(times)[len(times) // 2])
--- prints
259.5
10
--- text
Four numbers tell you most about a service: how many requests, how many errors, how long they take, and how full the machine is. People call them the **golden signals**.

An **SLO** is a goal, such as "99.9 percent of the requests work". The rest, 0.1 percent, is your error budget. If you used it up, stop with new features, and repair.
--- task
Write percentile(values, p): sort the values, and take the one at place ceil(p / 100 * n), counted from 1. It returns None for an empty list. Write summary(requests), for a list of (status, ms). Return {"count", "error_rate", "p50", "p95"}. error_rate is the share of statuses from 500, and 0 without requests. Write budget_left(count, errors, goal), the share of the error budget that is left: with 10000 requests, 4 errors and a goal of 0.999, it is 0.6. It can be negative. Round it to 3 decimals.
--- start
import math


def percentile(values, p):
    pass


def summary(requests):
    pass


def budget_left(count, errors, goal):
    pass


print(percentile([10, 20, 30, 40], 50))
--- answer
import math


def percentile(values, p):
    if not values:
        return None
    place = max(1, math.ceil(p / 100 * len(values)))
    return sorted(values)[place - 1]


def summary(requests):
    times = [ms for status, ms in requests]
    errors = [status for status, ms in requests if status >= 500]
    return {
        "count": len(requests),
        "error_rate": len(errors) / len(requests) if requests else 0,
        "p50": percentile(times, 50),
        "p95": percentile(times, 95),
    }


def budget_left(count, errors, goal):
    allowed = count * (1 - goal)
    return round(1 - errors / allowed, 3)


print(percentile([10, 20, 30, 40], 50))
--- check Percentiles are right
return gives('percentile([40, 10, 30, 20], 50)', 20) and gives('percentile(list(range(1, 101)), 95)', 95) and gives('percentile([7], 99)', 7) and gives('percentile([], 50)', None)
> Places are counted from 1, but a list starts at 0.
--- check The summary is right
return summary([(200, 10), (200, 20), (500, 900), (404, 30)]) == {'count': 4, 'error_rate': 0.25, 'p50': 20, 'p95': 900}
> A 404 is a mistake of the caller, and does not count as an error.
--- check No requests do not crash it
return summary([]) == {'count': 0, 'error_rate': 0, 'p50': None, 'p95': None}
> Do not divide by 0.
--- check The error budget is right
return gives('budget_left(10000, 4, 0.999)', 0.6) and gives('budget_left(1000, 0, 0.99)', 1.0) and gives('budget_left(1000, 20, 0.99)', -1.0)
> The budget is count * (1 - goal). Which share of it did the errors use?
--- hint
`place = math.ceil(p / 100 * len(values))`, and then `sorted(values)[place - 1]`.
--- hint
Make two lists from the requests: the times and the errors.
--- hint
`round(1 - errors / (count * (1 - goal)), 3)`
=== shutdown | Start well, stop well
--- text
You put a new version online. The old server must stop. If you just kill it, some people lose their request in the middle. A **graceful shutdown** says: take no new requests, finish the ones that run, close the database, and then stop. But do not wait forever.

A server also answers two questions for the machine around it. `/live`: does the program still run? If not, start it again. `/ready`: can it take requests? If not, send them to another one for now.
--- code
import asyncio

async def main():
    task = asyncio.create_task(asyncio.sleep(0.01, "finished"))
    done, pending = await asyncio.wait([task], timeout=1)
    print(len(done), len(pending), task.result())

asyncio.run(main())
--- prints
1 0 finished
--- text
`asyncio.wait` waits for tasks up to a time limit, and tells you which are done. It cancels nothing by itself.

This is how servers run in **containers**, for example with Docker and Kubernetes. The system sends a signal called SIGTERM, waits some seconds, and then kills the process.
--- task
Write a class Server. ready() is True until stop is called. handle(work) runs work(), an async function, and returns its result, or raises Closed after stop was called. stop(limit, close) takes no new work, waits at most limit seconds for the work that runs, cancels the rest, then calls close(), and returns how many were cancelled. close must run in every case, and last.
--- start
import asyncio


class Closed(Exception):
    pass


class Server:
    def __init__(self):
        self.is_open = True
        self.running = set()

    def ready(self):
        return self.is_open

    async def handle(self, work):
        return await work()

    async def stop(self, limit, close):
        close()
        return 0
--- answer
import asyncio


class Closed(Exception):
    pass


class Server:
    def __init__(self):
        self.is_open = True
        self.running = set()

    def ready(self):
        return self.is_open

    async def handle(self, work):
        if not self.is_open:
            raise Closed("The server is stopping")
        task = asyncio.create_task(work())
        self.running.add(task)
        try:
            return await task
        finally:
            self.running.discard(task)

    async def stop(self, limit, close):
        self.is_open = False
        pending = set()
        if self.running:
            done, pending = await asyncio.wait(set(self.running), timeout=limit)
        for task in pending:
            task.cancel()
        await asyncio.gather(*pending, return_exceptions=True)
        close()
        return len(pending)
--- check It works while it is open
async def work(): return 5
s = Server()
return s.ready() is True and asyncio.run(s.handle(work)) == 5
> handle returns the result of the work.
--- check After stop it takes nothing new
async def work(): return 5
async def main():
    s = Server()
    n = await s.stop(0.1, lambda: None)
    try: await s.handle(work)
    except Closed: return n == 0 and s.ready() is False
return asyncio.run(main()) is True
> Set is_open to False, and look at it at the start of handle. asyncio.wait does not accept an empty set.
--- check Running work can finish, and close comes last
log = []
async def work():
    await asyncio.sleep(0.03)
    log.append('work')
    return 1
async def main():
    s = Server()
    t = asyncio.create_task(s.handle(work))
    await asyncio.sleep(0)
    await asyncio.sleep(0)
    n = await s.stop(1, lambda: log.append('close'))
    return n, await t
return asyncio.run(main()) == (0, 1) and log == ['work', 'close']
> Start the work with create_task, and keep the task in self.running.
--- check Slow work is cancelled
log = []
async def work():
    try: await asyncio.sleep(5)
    except asyncio.CancelledError:
        log.append('cancelled')
        raise
async def main():
    s = Server()
    t = asyncio.create_task(s.handle(work))
    await asyncio.sleep(0.005)
    n = await s.stop(0.02, lambda: log.append('close'))
    await asyncio.gather(t, return_exceptions=True)
    return n
return asyncio.run(main()) == 1 and log == ['cancelled', 'close']
> asyncio.wait gives you done and pending. Cancel the pending ones, and wait for them with gather before you close.
--- hint
In handle: `task = asyncio.create_task(work())`, add it to running, await it, and remove it in a finally.
--- hint
In stop: `done, pending = await asyncio.wait(set(self.running), timeout=limit)`, but only if something runs.
--- hint
Cancel each pending task, then `await asyncio.gather(*pending, return_exceptions=True)`, then `close()`.
"""#)
}
