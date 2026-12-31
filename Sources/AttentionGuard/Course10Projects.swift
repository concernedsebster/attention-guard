extension Course {
    static let projects = chapter("Projects", #"""
=== shortener | A link shortener
--- text
From here on, you build complete small services. The steps are yours. Read the task twice, make a plan, and build one part after the other.

A link shortener turns a long address into a short code. The code can come from a counter: 1, 2, 3 and so on. In **base 62** (digits, small and capital letters), the number stays short. Six signs are enough for 56 billion links.
--- code
number = 125
digits = []
while number > 0:
    number, rest = divmod(number, 62)
    digits.append(rest)
print(digits[::-1])
--- prints
[2, 1]
--- text
125 is 2 times 62 plus 1. The loop gives the last digit first, so you turn the list around.

Think about the edges: a bad address, a code that is not there, a code that somebody chose, and counting the clicks without losing one.
--- task
Write encode(number) with ALPHABET, for numbers from 1. Then write a class Shortener(db) that makes its own table. create(url, code=None) accepts only http and https with a host, or raises a ValueError. It returns the code: encode of the row id, or the chosen one. A chosen code that is taken raises a Taken. If a chosen code later clashes with a calculated one, take the next free one. visit(code) counts the click and returns the url, or None. clicks(code) returns the count, or None.
--- start
import sqlite3
from urllib.parse import urlsplit

ALPHABET = "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"


class Taken(Exception):
    pass


def encode(number):
    pass


class Shortener:
    def __init__(self, db):
        self.db = db

    def create(self, url, code=None):
        pass

    def visit(self, code):
        pass

    def clicks(self, code):
        pass


links = Shortener(sqlite3.connect(":memory:"))
print(encode(125))
--- answer
import sqlite3
from urllib.parse import urlsplit

ALPHABET = "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"


class Taken(Exception):
    pass


def encode(number):
    code = ""
    while number > 0:
        number, rest = divmod(number, 62)
        code = ALPHABET[rest] + code
    return code


class Shortener:
    def __init__(self, db):
        self.db = db
        db.execute("CREATE TABLE IF NOT EXISTS links (code TEXT PRIMARY KEY, url TEXT NOT NULL, clicks INTEGER NOT NULL DEFAULT 0)")
        db.execute("CREATE TABLE IF NOT EXISTS numbers (id INTEGER PRIMARY KEY AUTOINCREMENT)")

    def store(self, code, url):
        try:
            with self.db:
                self.db.execute("INSERT INTO links (code, url) VALUES (?, ?)", (code, url))
            return True
        except sqlite3.IntegrityError:
            return False

    def create(self, url, code=None):
        parts = urlsplit(url)
        if parts.scheme not in ("http", "https") or not parts.hostname:
            raise ValueError("This is not a web address")
        if code is not None:
            if not self.store(code, url):
                raise Taken(code)
            return code
        while True:
            with self.db:
                number = self.db.execute("INSERT INTO numbers DEFAULT VALUES").lastrowid
            if self.store(encode(number), url):
                return encode(number)

    def visit(self, code):
        with self.db:
            self.db.execute("UPDATE links SET clicks = clicks + 1 WHERE code = ?", (code,))
        row = self.db.execute("SELECT url FROM links WHERE code = ?", (code,)).fetchone()
        return row[0] if row else None

    def clicks(self, code):
        row = self.db.execute("SELECT clicks FROM links WHERE code = ?", (code,)).fetchone()
        return row[0] if row else None


links = Shortener(sqlite3.connect(":memory:"))
print(encode(125))
--- check encode makes short codes
return gives('encode(1)', '1') and gives('encode(61)', 'Z') and gives('encode(62)', '10') and gives('encode(125)', '21')
> Take the rest of the division by 62, put its sign in front, and go on with the whole part.
--- check A link can be made and visited
s = Shortener(sqlite3.connect(':memory:'))
a, b = s.create('https://a.example/x'), s.create('http://b.example')
return a != b and s.visit(a) == 'https://a.example/x' and s.visit(b) == 'http://b.example' and s.visit('nope') is None
> Store the code and the url in a table.
--- check Bad addresses are refused
def bad(u):
    try: Shortener(sqlite3.connect(':memory:')).create(u)
    except ValueError: return True
    return False
return all(bad(u) for u in ['hello', 'javascript:alert(1)', 'ftp://x.y/z', 'https://', ''])
> urlsplit gives you scheme and hostname. Check both.
--- check Clicks are counted
s = Shortener(sqlite3.connect(':memory:'))
c = s.create('https://a.example')
for _ in range(3): s.visit(c)
return s.clicks(c) == 3 and s.clicks('nope') is None and s.clicks(s.create('https://b.example')) == 0
> Let the database count: SET clicks = clicks + 1.
--- check Chosen codes work, and never break others
s = Shortener(sqlite3.connect(':memory:'))
s.create('https://own.example', '1'), s.create('https://own.example', '2')
try: s.create('https://x.example', '1')
except Taken: pass
else: return False
codes = [s.create(f'https://{n}.example') for n in range(4)]
return len(set(codes) | {'1', '2'}) == 6 and s.visit('1') == 'https://own.example' and s.visit(codes[0]) == 'https://0.example'
> The code must be a primary key, so that a clash raises an IntegrityError. For your own codes, try the next number.
--- hint
Start with encode, and test it. Then the table with code, url and clicks.
--- hint
Write a method store(code, url), which returns False on an IntegrityError. Both kinds of code can use it.
--- hint
For calculated codes, loop: get a new number, encode it, try to store it, and return when it worked. A second table with AUTOINCREMENT gives new numbers.
=== taskapi | A task API with accounts
--- text
Now put the web part, the accounts and the rules together. This is the kind of API that most companies run.

Plan it from outside to inside. Which routes are there? What goes in, and what comes out? Who may do what? Then write the dependencies, and after that the routes.
--- code
from fastapi import FastAPI
from fastapi.testclient import TestClient

def make_app():
    app = FastAPI()
    counter = {"value": 0}

    @app.post("/count")
    def count():
        counter["value"] += 1
        return counter

    return app

print(TestClient(make_app()).post("/count").json())
print(TestClient(make_app()).post("/count").json())
--- prints
{'value': 1}
{'value': 1}
--- text
A function that makes the app gives each test its own data. Use this form here too.
--- task
Write make_app(). POST /signup with name and password (at least 8 signs) answers 201 with {"token": ...}. A taken name is 409. All other routes need "Authorization: Bearer TOKEN", or answer 401. POST /tasks with title (at least 1 sign) answers 201 with {"id", "title", "done"}. GET /tasks answers the own tasks, and with ?done=true or ?done=false only those. PATCH /tasks/{id} with done answers the task. A task of somebody else is 404, like one that does not exist.
--- start
import secrets
from typing import Optional

from fastapi import Depends, FastAPI, Header, HTTPException
from fastapi.testclient import TestClient
from pydantic import BaseModel, Field


def make_app():
    app = FastAPI()

    return app


client = TestClient(make_app())
print(client.post("/signup", json={"name": "ada", "password": "12345678"}).status_code)
--- answer
import hashlib
import secrets
from typing import Optional

from fastapi import Depends, FastAPI, Header, HTTPException
from fastapi.testclient import TestClient
from pydantic import BaseModel, Field


class Signup(BaseModel):
    name: str = Field(min_length=1)
    password: str = Field(min_length=8)


class TaskIn(BaseModel):
    title: str = Field(min_length=1)


class TaskChange(BaseModel):
    done: bool


class TaskOut(BaseModel):
    id: int
    title: str
    done: bool


def make_app():
    app = FastAPI()
    users = {}
    tokens = {}
    tasks = {}

    def current_user(authorization: str = Header("")):
        kind, space, token = authorization.partition(" ")
        if kind != "Bearer" or token not in tokens:
            raise HTTPException(status_code=401, detail="Please log in")
        return tokens[token]

    @app.post("/signup", status_code=201)
    def signup(body: Signup):
        if body.name in users:
            raise HTTPException(status_code=409, detail="This name is taken")
        salt = secrets.token_bytes(16)
        users[body.name] = (salt, hashlib.pbkdf2_hmac("sha256", body.password.encode(), salt, 20000))
        token = secrets.token_urlsafe(32)
        tokens[token] = body.name
        return {"token": token}

    @app.post("/tasks", status_code=201, response_model=TaskOut)
    def create(body: TaskIn, user: str = Depends(current_user)):
        id = len(tasks) + 1
        tasks[id] = {"id": id, "title": body.title, "done": False, "owner": user}
        return tasks[id]

    @app.get("/tasks")
    def read(done: Optional[bool] = None, user: str = Depends(current_user)):
        own = [task for task in tasks.values() if task["owner"] == user]
        return [TaskOut(**task) for task in own if done is None or task["done"] == done]

    @app.patch("/tasks/{id}", response_model=TaskOut)
    def change(id: int, body: TaskChange, user: str = Depends(current_user)):
        task = tasks.get(id)
        if task is None or task["owner"] != user:
            raise HTTPException(status_code=404, detail="No such task")
        task["done"] = body.done
        return task

    return app


client = TestClient(make_app())
print(client.post("/signup", json={"name": "ada", "password": "12345678"}).status_code)
--- check Signup works once for each name
c = TestClient(make_app())
b = {'name': 'ada', 'password': '12345678'}
r = c.post('/signup', json=b)
return r.status_code == 201 and len(r.json()['token']) >= 16 and c.post('/signup', json=b).status_code == 409 and c.post('/signup', json={'name': 'bo', 'password': '1'}).status_code == 422
> A model with Field(min_length=8) checks the password.
--- check Without a token there is a 401
c = TestClient(make_app())
return [c.get('/tasks').status_code, c.post('/tasks', json={'title': 'x'}).status_code, c.patch('/tasks/1', json={'done': True}).status_code, c.get('/tasks', headers={'Authorization': 'Bearer x'}).status_code] == [401] * 4
> Write a dependency current_user, and use it in all three routes.
--- check Tasks can be made and read
c = TestClient(make_app())
h = {'Authorization': 'Bearer ' + c.post('/signup', json={'name': 'ada', 'password': '12345678'}).json()['token']}
r = c.post('/tasks', json={'title': 'Read'}, headers=h)
return r.status_code == 201 and r.json() == {'id': 1, 'title': 'Read', 'done': False} and c.get('/tasks', headers=h).json() == [r.json()] and c.post('/tasks', json={'title': ''}, headers=h).status_code == 422
> The owner must not be in the answer. Use a response_model or choose the fields.
--- check Tasks can be done and filtered
c = TestClient(make_app())
h = {'Authorization': 'Bearer ' + c.post('/signup', json={'name': 'ada', 'password': '12345678'}).json()['token']}
for t in 'ab': c.post('/tasks', json={'title': t}, headers=h)
r = c.patch('/tasks/2', json={'done': True}, headers=h)
names = lambda q: [t['title'] for t in c.get('/tasks' + q, headers=h).json()]
return r.json() == {'id': 2, 'title': 'b', 'done': True} and names('') == ['a', 'b'] and names('?done=true') == ['b'] and names('?done=false') == ['a']
> done: Optional[bool] = None is a query parameter with three states. False is not the same as None.
--- check Nobody sees the tasks of others
c = TestClient(make_app())
hs = [{'Authorization': 'Bearer ' + c.post('/signup', json={'name': n, 'password': '12345678'}).json()['token']} for n in ('ada', 'bo')]
i = c.post('/tasks', json={'title': 'x'}, headers=hs[0]).json()['id']
a, b = c.patch(f'/tasks/{i}', json={'done': True}, headers=hs[1]), c.patch('/tasks/99', json={'done': True}, headers=hs[1])
return a.status_code == b.status_code == 404 and a.json() == b.json() and c.get('/tasks', headers=hs[1]).json() == [] and c.get('/tasks', headers=hs[0]).json()[0]['done'] is False
> Use the same message for both cases.
--- hint
Inside of make_app, keep three dictionaries: users, tokens and tasks. Write signup first.
--- hint
current_user reads the header as in the lesson about Depends, and returns the name.
--- hint
Keep the owner in the stored task, and send it through TaskOut, which has only id, title and done.
=== gateway | An AI gateway
--- text
Many companies put one service between their apps and the AI models. It checks who asks, limits how often, remembers answers, tries again when something fails, and counts the cost. You wrote each of these parts already.

The order is the design. The cheap checks come first. An answer from the cache costs nothing, so it does not count for the budget. And a failed call must not be remembered.
--- code
import hashlib
import json

request = {"model": "small", "messages": [{"role": "user", "content": "hi"}]}
key = hashlib.sha256(json.dumps(request, sort_keys=True).encode()).hexdigest()
print(key[:8] == hashlib.sha256(json.dumps(dict(request), sort_keys=True).encode()).hexdigest()[:8])
--- prints
True
--- text
The same request gives the same key, so it is a good name for a cache entry.
--- task
Write a class Gateway(call, keys, budget, wait). call(messages) returns {"text", "cost"} or raises a Busy. keys is a dictionary from API key to user. ask(key, messages) returns (status, body). An unknown key is (401, {"error": "unknown key"}). The same messages as before from any user give (200, {"text", "cached": True}), free. A user who spent budget or more gets (402, {"error": "budget is used up"}). If not, call the model, with up to 3 tries on Busy, and wait(1), wait(2) between them. After that it is (503, {"error": "try again later"}). Success is (200, {"text", "cached": False}), and adds the cost to spent[user].
--- start
import hashlib
import json


class Busy(Exception):
    pass


class Gateway:
    def __init__(self, call, keys, budget, wait):
        self.call = call
        self.keys = keys
        self.budget = budget
        self.wait = wait
        self.spent = {}

    def ask(self, key, messages):
        answer = self.call(messages)
        return 200, {"text": answer["text"], "cached": False}


gateway = Gateway(lambda messages: {"text": "hi", "cost": 1}, {"k1": "ada"}, 5, print)
print(gateway.ask("k1", [{"role": "user", "content": "Hello"}]))
--- answer
import hashlib
import json


class Busy(Exception):
    pass


class Gateway:
    def __init__(self, call, keys, budget, wait):
        self.call = call
        self.keys = keys
        self.budget = budget
        self.wait = wait
        self.spent = {}
        self.cache = {}

    def call_with_retry(self, messages, tries=3):
        for attempt in range(tries):
            try:
                return self.call(messages)
            except Busy:
                if attempt == tries - 1:
                    raise
                self.wait(2 ** attempt)

    def ask(self, key, messages):
        user = self.keys.get(key)
        if user is None:
            return 401, {"error": "unknown key"}
        name = hashlib.sha256(json.dumps(messages, sort_keys=True).encode()).hexdigest()
        if name in self.cache:
            return 200, {"text": self.cache[name], "cached": True}
        if self.spent.get(user, 0) >= self.budget:
            return 402, {"error": "budget is used up"}
        try:
            answer = self.call_with_retry(messages)
        except Busy:
            return 503, {"error": "try again later"}
        self.spent[user] = self.spent.get(user, 0) + answer["cost"]
        self.cache[name] = answer["text"]
        return 200, {"text": answer["text"], "cached": False}


gateway = Gateway(lambda messages: {"text": "hi", "cost": 1}, {"k1": "ada"}, 5, print)
print(gateway.ask("k1", [{"role": "user", "content": "Hello"}]))
--- check An unknown key never reaches the model
n = []
g = Gateway(lambda m: n.append(1), {'k': 'ada'}, 5, None)
return g.ask('x', []) == (401, {'error': 'unknown key'}) and n == []
> Check the key first.
--- check The same question is free the second time
n = []
g = Gateway(lambda m: n.append(1) or {'text': 'hi', 'cost': 2}, {'k': 'ada', 'j': 'bo'}, 5, None)
q = [{'role': 'user', 'content': 'a'}]
r = [g.ask('k', q), g.ask('j', q), g.ask('k', [{'content': 'a', 'role': 'user'}])]
return r == [(200, {'text': 'hi', 'cached': False}), (200, {'text': 'hi', 'cached': True}), (200, {'text': 'hi', 'cached': True})] and len(n) == 1 and g.spent == {'ada': 2}
> Make a key from the messages with json.dumps and sort_keys=True.
--- check The budget stops new questions, but not the cache
g = Gateway(lambda m: {'text': 'hi', 'cost': 3}, {'k': 'ada', 'j': 'bo'}, 5, None)
ask = lambda k, t: g.ask(k, [{'role': 'user', 'content': t}])
r = [ask('k', 'a')[0], ask('k', 'b')[0], ask('k', 'c'), ask('k', 'a')[0], ask('j', 'c')[0]]
return r == [200, 200, (402, {'error': 'budget is used up'}), 200, 200]
> Look into the cache before you look at the budget.
--- check A short problem is hidden
state, waits = [2], []
def call(m):
    if state[0]:
        state[0] -= 1
        raise Busy()
    return {'text': 'ok', 'cost': 1}
g = Gateway(call, {'k': 'ada'}, 5, waits.append)
return g.ask('k', []) == (200, {'text': 'ok', 'cached': False}) and waits == [1, 2] and g.spent == {'ada': 1}
> Three tries, with a wait of 1 and then 2 seconds between them.
--- check A long problem is a 503, and is not remembered
state, n, waits = {'down': True}, [], []
def call(m):
    n.append(1)
    if state['down']: raise Busy()
    return {'text': 'ok', 'cost': 1}
g = Gateway(call, {'k': 'ada'}, 5, waits.append)
first = g.ask('k', [])
state['down'] = False
return first == (503, {'error': 'try again later'}) and len(n) == 4 - 1 and waits == [1, 2] and g.ask('k', []) == (200, {'text': 'ok', 'cached': False})
> Store an answer only after a success. Do not wait after the last try.
--- hint
Write the steps as comments first: key, cache, budget, call, store.
--- hint
Put the retries into their own method. You wrote it in the lesson about retries.
--- hint
`hashlib.sha256(json.dumps(messages, sort_keys=True).encode()).hexdigest()` is the name in the cache.
=== support | A support desk with AI
--- text
A model that answers customers must know your documents, must not invent things, and must know when to stop and call a person.

So the flow is: search the notes, refuse if nothing fits, ask the model with the notes, check that its source is real, and hand over to a person if anything is wrong. The model is only one step in it. The code around it makes it safe.
--- code
def words(text):
    return set(text.lower().replace("?", "").replace(".", "").split())

print(len(words("How long is a refund?") & words("A refund takes 5 days.")))
--- prints
2
--- text
This simple search counts common words. A real one uses embeddings, as you know. The rest of the program does not care which one it is.
--- task
Write answer(question, notes, model). notes is a dictionary from id to text. Find the 2 notes with the most common words, leave out notes with fewer than 2 common words, and sort equal ones by id. If none is left, return {"status": "human", "reason": "no notes"} without asking the model. Call model(prompt), where the prompt has a line "[ID] TEXT" for each note, and the line "Question: QUESTION" at the end. The model returns JSON text with "answer" and "source". If the JSON is broken, or the source is not one of the given ids, ask one more time. If it is wrong again, return {"status": "human", "reason": "bad answer"}. If it is right, return {"status": "answered", "answer": ..., "source": ...}.
--- start
import json


def words(text):
    return set(text.lower().replace("?", "").replace(".", "").split())


def answer(question, notes, model):
    pass


NOTES = {
    "refunds": "A refund takes 5 days.",
    "hours": "The shop is open on Sunday.",
    "receipt": "A refund needs a receipt.",
}
print(answer("How long takes a refund?", NOTES, lambda prompt: '{"answer": "5 days", "source": "refunds"}'))
--- answer
import json


def words(text):
    return set(text.lower().replace("?", "").replace(".", "").split())


def search(question, notes, count=2):
    scored = [(len(words(question) & words(text)), id) for id, text in notes.items()]
    good = sorted([(-score, id) for score, id in scored if score >= 2])
    return [id for score, id in good[:count]]


def read(text, allowed):
    try:
        data = json.loads(text)
        if data["source"] in allowed and isinstance(data["answer"], str):
            return data
    except (ValueError, KeyError, TypeError):
        pass
    return None


def answer(question, notes, model):
    found = search(question, notes)
    if not found:
        return {"status": "human", "reason": "no notes"}
    lines = [f"[{id}] {notes[id]}" for id in found]
    prompt = "\n".join(lines + [f"Question: {question}"])
    for _ in range(2):
        data = read(model(prompt), found)
        if data:
            return {"status": "answered", "answer": data["answer"], "source": data["source"]}
    return {"status": "human", "reason": "bad answer"}


NOTES = {
    "refunds": "A refund takes 5 days.",
    "hours": "The shop is open on Sunday.",
    "receipt": "A refund needs a receipt.",
}
print(answer("How long takes a refund?", NOTES, lambda prompt: '{"answer": "5 days", "source": "refunds"}'))
--- check A good answer comes through
return answer('How long takes a refund?', NOTES, lambda p: '{"answer": "5 days", "source": "refunds"}') == {'status': 'answered', 'answer': '5 days', 'source': 'refunds'}
> Read the JSON, and return the three keys.
--- check The prompt has the right notes in the right order
seen = []
answer('How long takes a refund?', NOTES, lambda p: seen.append(p) or '{"answer": "x", "source": "refunds"}')
return seen[0].strip().splitlines()[-1] == 'Question: How long takes a refund?' and '[refunds] A refund takes 5 days.' in seen[0] and '[receipt] A refund needs a receipt.' in seen[0] and '[hours]' not in seen[0] and seen[0].index('[refunds]') < seen[0].index('[receipt]')
> Count the common words, keep 2 or more, and put the best first.
--- check Without notes, no model is asked
n = []
return answer('Do you like cats?', NOTES, n.append) == {'status': 'human', 'reason': 'no notes'} and n == []
> Return before you call the model.
--- check A bad answer gets a second chance
replies = ['Sorry!', '{"answer": "5 days", "source": "refunds"}']
return answer('How long takes a refund?', NOTES, lambda p: replies.pop(0))['status'] == 'answered'
> Catch the error of json.loads, and try again in a loop of two.
--- check An invented source goes to a person
n = []
def model(p):
    n.append(1)
    return '{"answer": "Free money", "source": "hours"}'
r = answer('How long takes a refund?', NOTES, model)
return r == {'status': 'human', 'reason': 'bad answer'} and len(n) == 2 and answer('How long takes a refund?', NOTES, lambda p: '[1]')['status'] == 'human' and answer('How long takes a refund?', NOTES, lambda p: '{"answer": "x"}')['status'] == 'human'
> The source must be one of the ids that you gave to the model. The JSON can also be a list, or miss a key.
--- hint
Cut it into three functions: search, read and answer. Test search alone first.
--- hint
Sort tuples of (-score, id). Then the best comes first, and equal ones follow the id.
--- hint
read returns the data or None, and catches ValueError, KeyError and TypeError. In answer, use `for _ in range(2):`.
=== scheduler | A workflow engine
--- text
The last project. A backend often has steps that depend on each other: load the data, then clean it, then train and report. Some can run at the same time, some must wait, and some fail.

Tools such as Airflow and Temporal do this. The heart of it is a graph. A step is ready when everything before it is done.
--- code
needs = {"load": [], "clean": ["load"], "report": ["clean"], "mail": ["clean"]}
done = {"load", "clean"}
print([step for step in needs if step not in done and all(before in done for before in needs[step])])
--- prints
['report', 'mail']
--- text
`all` is True if each value is true. If no step is ready, but some are left, there is a circle: A waits for B, and B waits for A. Find that before you start.

Go in **rounds**: take all ready steps, run them together, look at the results, and repeat. You need async, errors, retries and graphs. You know them all.
--- task
Write plan(needs), which returns a list of rounds, each a sorted list of steps that can run together. A circle, or a need that does not exist, raises a ValueError. Then write the async function run(steps, tries=2). steps is a dictionary from name to (function, needs). Each async function gets a dictionary with the results of its needs. The steps of a round run together. A step that raises is tried again, up to tries times. If it still fails, all steps that need it, also through others, are skipped, and the rest goes on. Return a dictionary from name to ("done", result), ("failed", text of the error) or ("skipped", None).
--- start
import asyncio


def plan(needs):
    pass


async def run(steps, tries=2):
    pass


print(plan({"load": [], "clean": ["load"], "report": ["clean"], "mail": ["clean"]}))
--- answer
import asyncio


def plan(needs):
    for before in needs.values():
        for name in before:
            if name not in needs:
                raise ValueError(f"Unknown step: {name}")
    rounds = []
    done = set()
    while len(done) < len(needs):
        ready = sorted(step for step in needs if step not in done and all(before in done for before in needs[step]))
        if not ready:
            raise ValueError("The steps wait for each other")
        rounds.append(ready)
        done.update(ready)
    return rounds


async def run(steps, tries=2):
    results = {}

    async def one(name):
        function, needs = steps[name]
        if any(results[before][0] != "done" for before in needs):
            return "skipped", None
        inputs = {before: results[before][1] for before in needs}
        for attempt in range(tries):
            try:
                return "done", await function(inputs)
            except Exception as error:
                message = str(error)
        return "failed", message

    for names in plan({name: needs for name, (function, needs) in steps.items()}):
        answers = await asyncio.gather(*[one(name) for name in names])
        results.update(zip(names, answers))
    return results


print(plan({"load": [], "clean": ["load"], "report": ["clean"], "mail": ["clean"]}))
--- check The plan has the right rounds
return gives('plan({"load": [], "clean": ["load"], "report": ["clean"], "mail": ["clean"]})', [['load'], ['clean'], ['mail', 'report']]) and gives('plan({})', []) and gives('plan({"d": ["b", "c"], "c": ["a"], "b": [], "a": []})', [['a', 'b'], ['c'], ['d']])
> In each round, take all steps whose needs are done.
--- check Circles and unknown needs are found
return raises('plan({"a": ["b"], "b": ["a"]})', ValueError) and raises('plan({"a": ["a"]})', ValueError) and raises('plan({"a": ["ghost"]})', ValueError)
> If steps are left, but none is ready, raise.
--- check Results flow through the steps
async def two(i): return 2
async def double(i): return i['two'] * 2
async def add(i): return i['two'] + i['double']
return asyncio.run(run({'add': (add, ['two', 'double']), 'double': (double, ['two']), 'two': (two, [])})) == {'two': ('done', 2), 'double': ('done', 4), 'add': ('done', 6)}
> Give each function a dictionary with the results of its needs.
--- check A round runs together
import time
async def slow(i): await asyncio.sleep(0.05)
t = time.perf_counter()
asyncio.run(run({n: (slow, []) for n in 'abcdef'}))
return time.perf_counter() - t < 0.2
> Use gather for all steps of a round.
--- check A failure is tried again, and then skips what follows
n = {'flaky': 0, 'bad': 0}
async def flaky(i):
    n['flaky'] += 1
    if n['flaky'] == 1: raise ValueError('once')
    return 'ok'
async def bad(i):
    n['bad'] += 1
    raise ValueError('broken')
async def fine(i): return 1
r = asyncio.run(run({'flaky': (flaky, []), 'bad': (bad, []), 'b': (fine, ['bad']), 'c': (fine, ['b', 'flaky']), 'd': (fine, ['flaky'])}))
return r == {'flaky': ('done', 'ok'), 'bad': ('failed', 'broken'), 'b': ('skipped', None), 'c': ('skipped', None), 'd': ('done', 1)} and n['bad'] == 2
> A step is skipped if one of its needs is not done. That also covers steps further away.
--- hint
plan is the example of the lesson in a while loop, with two checks for errors.
--- hint
In run, write an inner function one(name), which returns the tuple. Go through the rounds of plan, and use gather in each.
--- hint
In one: first look if a need has a status other than done, and return skipped. Then try the function in a loop, and return failed after it.
"""#)
}
