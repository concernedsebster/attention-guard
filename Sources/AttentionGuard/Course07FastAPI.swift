extension Course {
    static let fastapi = chapter("FastAPI", #"""
=== fastfirst | Your first real API
--- text
You built a small framework with your own hands. Now you use a real one. **FastAPI** is one of the most popular tools for Python backends. You will know almost everything in it already.
--- code
from fastapi import FastAPI
from fastapi.testclient import TestClient

app = FastAPI()

@app.get("/hello")
def hello():
    return {"message": "Hi"}

client = TestClient(app)
answer = client.get("/hello")
print(answer.status_code, answer.json())
--- prints
200 {'message': 'Hi'}
--- text
The decorator stores the function as a route. What you return becomes JSON. The `TestClient` sends requests without a real server.

In this chapter, the app uses a small copy of FastAPI with the same names, so you need no installation. On your own computer, you run `pip install "fastapi[standard]"` and then `fastapi dev main.py`. Open `/docs` there: FastAPI writes the documentation for you.

A part in braces goes to the parameter with the same name. The **type hint** turns it into a number, and refuses everything else with a 422.
--- code
from fastapi import FastAPI
from fastapi.testclient import TestClient

app = FastAPI()

@app.get("/double/{number}")
def double(number: int):
    return {"result": number * 2}

client = TestClient(app)
print(client.get("/double/4").json())
print(client.get("/double/x").status_code)
--- prints
{'result': 8}
422
--- task
Build an API with two routes. GET /health answers {"status": "ok"}. GET /greet/{name}/{times} answers {"text": ...}, with "Hello NAME!" repeated times times, and a space between them. times is a number.
--- start
from fastapi import FastAPI
from fastapi.testclient import TestClient

app = FastAPI()


# Write the two routes here.


client = TestClient(app)
print(client.get("/health").status_code)
print(client.get("/greet/Ada/2").status_code)
--- answer
from fastapi import FastAPI
from fastapi.testclient import TestClient

app = FastAPI()


@app.get("/health")
def health():
    return {"status": "ok"}


@app.get("/greet/{name}/{times}")
def greet(name: str, times: int):
    return {"text": " ".join([f"Hello {name}!"] * times)}


client = TestClient(app)
print(client.get("/health").json())
print(client.get("/greet/Ada/2").json())
--- check /health is ok
r = TestClient(app).get('/health')
return r.status_code == 200 and r.json() == {'status': 'ok'}
> Write @app.get("/health") above a function that returns a dictionary.
--- check /greet repeats the greeting
c = TestClient(app)
return c.get('/greet/Ada/2').json() == {'text': 'Hello Ada! Hello Ada!'} and c.get('/greet/Bo/1').json() == {'text': 'Hello Bo!'}
> [text] * 2 gives a list with the text twice. " ".join(...) puts it together.
--- check A wrong number is refused
return TestClient(app).get('/greet/Ada/many').status_code == 422
> FastAPI does this for you if you write times: int.
--- hint
Copy the shape of the first example for /health.
--- hint
The path is `"/greet/{name}/{times}"`, and the function is `def greet(name: str, times: int):`.
--- hint
`" ".join([f"Hello {name}!"] * times)`
=== models | Describe your data
--- text
You wrote a validation by hand, with many ifs. **Pydantic** does it from a class. You list the fields and their types. FastAPI reads the body of the request into it, and answers 422 with all problems if something is wrong.
--- code
from pydantic import BaseModel, Field, ValidationError

class Book(BaseModel):
    title: str = Field(min_length=1)
    pages: int = Field(gt=0)
    tags: list = []

print(Book(title="Dune", pages="612"))
try:
    Book(title="", pages=0)
except ValidationError:
    print("refused")
--- prints
Book(title='Dune', pages=612, tags=[])
refused
--- text
`gt` means greater than, and `ge` means greater or equal. A field without a first value is required. `Optional[str] = None` can be missing.

`model_dump()` turns the object into a dictionary.
--- code
from fastapi import FastAPI
from fastapi.testclient import TestClient
from pydantic import BaseModel

app = FastAPI()

class Note(BaseModel):
    text: str

@app.post("/notes", status_code=201)
def create(note: Note):
    return {"length": len(note.text)}

client = TestClient(app)
print(client.post("/notes", json={"text": "tea"}).json())
print(client.post("/notes", json={}).status_code)
--- prints
{'length': 3}
422
--- task
Write a model Order: item is a text with at least 1 letter, amount is a number of at least 1 and at most 10, and note is an optional text, None at first. POST /orders answers 201 with the fields of the order and an id, which counts from 1. Store the orders in the list orders.
--- start
from typing import Optional

from fastapi import FastAPI
from fastapi.testclient import TestClient
from pydantic import BaseModel, Field

app = FastAPI()
orders = []


class Order(BaseModel):
    item: str


# Write POST /orders here.


client = TestClient(app)
print(client.post("/orders", json={"item": "tea", "amount": 2}).status_code)
--- answer
from typing import Optional

from fastapi import FastAPI
from fastapi.testclient import TestClient
from pydantic import BaseModel, Field

app = FastAPI()
orders = []


class Order(BaseModel):
    item: str = Field(min_length=1)
    amount: int = Field(ge=1, le=10)
    note: Optional[str] = None


@app.post("/orders", status_code=201)
def create(order: Order):
    stored = {"id": len(orders) + 1, **order.model_dump()}
    orders.append(stored)
    return stored


client = TestClient(app)
print(client.post("/orders", json={"item": "tea", "amount": 2}).json())
--- check A good order gets an id
orders.clear()
c = TestClient(app)
a = c.post('/orders', json={'item': 'tea', 'amount': 2})
b = c.post('/orders', json={'item': 'cake', 'amount': 1, 'note': 'warm'})
return a.status_code == 201 and a.json() == {'id': 1, 'item': 'tea', 'amount': 2, 'note': None} and b.json() == {'id': 2, 'item': 'cake', 'amount': 1, 'note': 'warm'}
> {"id": ..., **order.model_dump()} puts the id and the fields together. Set status_code=201 in the decorator.
--- check The amount has limits
c = TestClient(app)
return [c.post('/orders', json={'item': 't', 'amount': a}).status_code for a in (0, 1, 10, 11)] == [422, 201, 201, 422]
> Field(ge=1, le=10) includes both ends.
--- check Bad bodies are refused and not stored
orders.clear()
c = TestClient(app)
codes = [c.post('/orders', json=b).status_code for b in ({}, {'item': '', 'amount': 1}, {'item': 'x'}, {'item': 5, 'amount': 1})]
return codes == [422] * 4 and orders == []
> A field without a first value is required. min_length=1 refuses an empty text.
--- hint
The fields are `item: str = Field(min_length=1)` and `amount: int = Field(ge=1, le=10)`.
--- hint
The third one is `note: Optional[str] = None`.
--- hint
`@app.post("/orders", status_code=201)` and `def create(order: Order):`.
=== apierrors | Say what went wrong
--- text
Inside of a route, you raise an `HTTPException` with a status and a detail. FastAPI makes the answer from it.
--- code
from fastapi import FastAPI, HTTPException
from fastapi.testclient import TestClient

app = FastAPI()
stock = {"tea": 5}

@app.get("/stock/{item}")
def read(item: str):
    if item not in stock:
        raise HTTPException(status_code=404, detail="No such item")
    return {"count": stock[item]}

client = TestClient(app)
print(client.get("/stock/milk").status_code, client.get("/stock/milk").json())
--- prints
404 {'detail': 'No such item'}
--- text
A parameter that is not in the path comes from the **query**: `/items?limit=5`. A first value makes it optional. `Query(10, le=100)` gives it a first value and a limit.
--- code
from fastapi import FastAPI, Query
from fastapi.testclient import TestClient

app = FastAPI()

@app.get("/items")
def items(limit: int = Query(10, ge=1, le=100)):
    return {"limit": limit}

client = TestClient(app)
print(client.get("/items").json(), client.get("/items?limit=500").status_code)
--- prints
{'limit': 10} 422
--- task
Build a small shop on the dictionary stock. GET /items answers a list of names with a count of at least minimum. minimum comes from the query, is 0 at first, and cannot be negative. The names are sorted. POST /items/{name}/buy takes amount from the query (1 at first, at least 1), lowers the count, and answers {"left": ...}. An unknown item is 404 with "No such item". Too little stock is 409 with "Only N left".
--- start
from fastapi import FastAPI, HTTPException, Query
from fastapi.testclient import TestClient

app = FastAPI()
stock = {"tea": 5, "cake": 1, "milk": 0}


# Write the two routes here.


client = TestClient(app)
print(client.get("/items?minimum=1").json())
--- answer
from fastapi import FastAPI, HTTPException, Query
from fastapi.testclient import TestClient

app = FastAPI()
stock = {"tea": 5, "cake": 1, "milk": 0}


@app.get("/items")
def items(minimum: int = Query(0, ge=0)):
    return sorted(name for name, count in stock.items() if count >= minimum)


@app.post("/items/{name}/buy")
def buy(name: str, amount: int = Query(1, ge=1)):
    if name not in stock:
        raise HTTPException(status_code=404, detail="No such item")
    if stock[name] < amount:
        raise HTTPException(status_code=409, detail=f"Only {stock[name]} left")
    stock[name] -= amount
    return {"left": stock[name]}


client = TestClient(app)
print(client.get("/items?minimum=1").json())
--- check The list can be filtered
c = TestClient(app)
return c.get('/items').json() == ['cake', 'milk', 'tea'] and c.get('/items?minimum=1').json() == ['cake', 'tea'] and c.get('/items?minimum=-1').status_code == 422
> A parameter with Query(0, ge=0) is optional and cannot be negative.
--- check Buying lowers the count
c = TestClient(app)
return c.post('/items/tea/buy').json() == {'left': 4} and c.post('/items/tea/buy?amount=3').json() == {'left': 1}
> name comes from the path, and amount from the query.
--- check An unknown item is a 404
r = TestClient(app).post('/items/gold/buy')
return r.status_code == 404 and r.json() == {'detail': 'No such item'}
> raise HTTPException(status_code=404, detail=...)
--- check Too much is a 409, and nothing changes
c = TestClient(app)
r = c.post('/items/cake/buy?amount=2')
return r.status_code == 409 and r.json() == {'detail': 'Only 1 left'} and stock['cake'] == 1 and c.post('/items/tea/buy?amount=0').status_code == 422
> Check before you change the count.
--- hint
`def items(minimum: int = Query(0, ge=0)):`
--- hint
`@app.post("/items/{name}/buy")` and `def buy(name: str, amount: int = Query(1, ge=1)):`.
--- hint
Two ifs that raise come first. Then `stock[name] -= amount`.
=== depends | Ask, and you will get
--- text
Many routes need the same things: a database, the present user, the settings. In FastAPI, a route says what it needs with `Depends`. FastAPI calls that function first, and hands you the result.
--- code
from fastapi import Depends, FastAPI, Header, HTTPException
from fastapi.testclient import TestClient

app = FastAPI()

def current_user(authorization: str = Header("")):
    if authorization != "Bearer abc":
        raise HTTPException(status_code=401, detail="Please log in")
    return {"name": "Ada"}

@app.get("/me")
def me(user: dict = Depends(current_user)):
    return user

client = TestClient(app)
print(client.get("/me").status_code)
print(client.get("/me", headers={"Authorization": "Bearer abc"}).json())
--- prints
401
{'name': 'Ada'}
--- text
Note that you write `Depends(current_user)` without calling it. A dependency can need other dependencies. If one raises, the route does not run.

In a test, you replace one: `app.dependency_overrides[current_user] = lambda: {"name": "Test"}`. You know this idea: it is dependency injection.
--- task
There are tokens in TOKENS. Write current_user, which reads the header Authorization with "Bearer TOKEN", and returns the user, or raises a 401. Write admin_only, which depends on current_user, and raises a 403 unless the role is admin. GET /me answers the user. DELETE /users/{name} is only for admins, removes the token's user from TOKENS, and answers {"deleted": name}.
--- start
from fastapi import Depends, FastAPI, Header, HTTPException
from fastapi.testclient import TestClient

app = FastAPI()
TOKENS = {
    "a1": {"name": "ada", "role": "admin"},
    "b2": {"name": "bo", "role": "member"},
}


def current_user(authorization: str = Header("")):
    pass


def admin_only(user: dict = Depends(current_user)):
    pass


client = TestClient(app)
print(client.get("/me", headers={"Authorization": "Bearer a1"}).status_code)
--- answer
from fastapi import Depends, FastAPI, Header, HTTPException
from fastapi.testclient import TestClient

app = FastAPI()
TOKENS = {
    "a1": {"name": "ada", "role": "admin"},
    "b2": {"name": "bo", "role": "member"},
}


def current_user(authorization: str = Header("")):
    kind, space, token = authorization.partition(" ")
    if kind != "Bearer" or token not in TOKENS:
        raise HTTPException(status_code=401, detail="Please log in")
    return TOKENS[token]


def admin_only(user: dict = Depends(current_user)):
    if user["role"] != "admin":
        raise HTTPException(status_code=403, detail="Only for admins")
    return user


@app.get("/me")
def me(user: dict = Depends(current_user)):
    return user


@app.delete("/users/{name}")
def delete_user(name: str, admin: dict = Depends(admin_only)):
    for token, user in list(TOKENS.items()):
        if user["name"] == name:
            del TOKENS[token]
    return {"deleted": name}


client = TestClient(app)
print(client.get("/me", headers={"Authorization": "Bearer a1"}).json())
--- check A good token shows the user
r = TestClient(app).get('/me', headers={'Authorization': 'Bearer b2'})
return r.status_code == 200 and r.json() == {'name': 'bo', 'role': 'member'}
> Cut the header at the space. The second part is the token.
--- check Everything else is a 401
c = TestClient(app)
return [c.get('/me', headers=h).status_code for h in ({}, {'Authorization': 'Bearer x'}, {'Authorization': 'a1'}, {'Authorization': 'Basic a1'})] == [401] * 4
> The header must start with Bearer. partition(" ") never raises.
--- check A member cannot delete
c = TestClient(app)
return c.delete('/users/ada', headers={'Authorization': 'Bearer b2'}).status_code == 403 and c.delete('/users/ada').status_code == 401 and 'a1' in TOKENS
> The route needs Depends(admin_only), and that one needs current_user.
--- check An admin can delete
c = TestClient(app)
r = c.delete('/users/bo', headers={'Authorization': 'Bearer a1'})
return r.json() == {'deleted': 'bo'} and c.get('/me', headers={'Authorization': 'Bearer b2'}).status_code == 401
> Go through list(TOKENS.items()), because you cannot change a dictionary while you loop over it.
--- check Dependencies can be replaced in a test
app.dependency_overrides[current_user] = lambda: {'name': 'test', 'role': 'member'}
return TestClient(app).get('/me').json()['name'] == 'test'
> /me must use Depends(current_user), and not call it directly.
--- hint
`kind, space, token = authorization.partition(" ")`
--- hint
admin_only looks at `user["role"]`, and returns the user.
--- hint
`def delete_user(name: str, admin: dict = Depends(admin_only)):`
=== routers | Grow without chaos
--- text
With 50 routes in one file, nobody finds anything. An `APIRouter` collects the routes of one topic. The app takes them all in. In a real project, each router has its own file.
--- code
from fastapi import APIRouter, FastAPI
from fastapi.testclient import TestClient

books = APIRouter(prefix="/books")

@books.get("/{id}")
def read(id: int):
    return {"id": id}

app = FastAPI()
app.include_router(books, prefix="/v1")
print(TestClient(app).get("/v1/books/7").json())
--- prints
{'id': 7}
--- text
`/v1` is the **version** of your API. If you must break something later, you make `/v2`, and the old callers keep working.

`response_model` says what goes out. Fields that are not in the model are dropped, so a secret cannot slip through. You use one model for the input and another for the output.
--- code
from fastapi import FastAPI
from fastapi.testclient import TestClient
from pydantic import BaseModel

class UserOut(BaseModel):
    name: str

app = FastAPI()

@app.get("/me", response_model=UserOut)
def me():
    return {"name": "Ada", "password_hash": "x9"}

print(TestClient(app).get("/me").json())
--- prints
{'name': 'Ada'}
--- task
Write a router users with the prefix /users. POST "" takes UserIn (name and password, at least 8 signs), stores id, name and password_hash (use fake_hash), and answers 201 with UserOut (id and name). GET "" answers a list of UserOut. Include it in the app under /v1. The password must never leave.
--- start
from typing import List

from fastapi import APIRouter, FastAPI
from fastapi.testclient import TestClient
from pydantic import BaseModel, Field

database = []


def fake_hash(password):
    return "hash:" + password[::-1]


app = FastAPI()
client = TestClient(app)
print(client.post("/v1/users", json={"name": "Ada", "password": "12345678"}).status_code)
--- answer
from typing import List

from fastapi import APIRouter, FastAPI
from fastapi.testclient import TestClient
from pydantic import BaseModel, Field

database = []


def fake_hash(password):
    return "hash:" + password[::-1]


class UserIn(BaseModel):
    name: str
    password: str = Field(min_length=8)


class UserOut(BaseModel):
    id: int
    name: str


users = APIRouter(prefix="/users")


@users.post("", status_code=201, response_model=UserOut)
def create(user: UserIn):
    stored = {"id": len(database) + 1, "name": user.name, "password_hash": fake_hash(user.password)}
    database.append(stored)
    return stored


@users.get("", response_model=List[UserOut])
def read_all():
    return database


app = FastAPI()
app.include_router(users, prefix="/v1")
client = TestClient(app)
print(client.post("/v1/users", json={"name": "Ada", "password": "12345678"}).json())
--- check A new user is created
database.clear()
r = TestClient(app).post('/v1/users', json={'name': 'Bo', 'password': 'abcdefgh'})
return r.status_code == 201 and r.json() == {'id': 1, 'name': 'Bo'}
> Set response_model=UserOut. The prefix of the router and the one of the app come together.
--- check Only the hash is stored
database.clear()
TestClient(app).post('/v1/users', json={'name': 'Bo', 'password': 'abcdefgh'})
return database == [{'id': 1, 'name': 'Bo', 'password_hash': 'hash:hgfedcba'}]
> Do not store user.model_dump(), because it has the password.
--- check The list shows only public fields
database.clear()
c = TestClient(app)
for n in ('a', 'b'): c.post('/v1/users', json={'name': n, 'password': '12345678'})
return c.get('/v1/users').json() == [{'id': 1, 'name': 'a'}, {'id': 2, 'name': 'b'}]
> For a list, write response_model=List[UserOut].
--- check A short password is refused
return TestClient(app).post('/v1/users', json={'name': 'a', 'password': '1234567'}).status_code == 422
> Field(min_length=8)
--- hint
You need two models: UserIn with a password, and UserOut with an id.
--- hint
`users = APIRouter(prefix="/users")`, then `@users.post("", status_code=201, response_model=UserOut)`.
--- hint
After the routes: `app.include_router(users, prefix="/v1")`.
=== apitests | Test the whole thing
--- text
A test of an API talks to it as a real caller does. It sends a request, and looks at the status and the body. Such tests stay correct when you change the code inside.

A good test has three parts: **arrange** (prepare the data), **act** (send the request), **assert** (check the answer). And each test starts fresh, so that the order does not matter.
--- code
from fastapi import FastAPI
from fastapi.testclient import TestClient

def make_app():
    app = FastAPI()
    notes = []

    @app.post("/notes", status_code=201)
    def add(text: str):
        notes.append(text)
        return {"count": len(notes)}

    return app

def test_add():
    client = TestClient(make_app())
    answer = client.post("/notes?text=tea")
    assert answer.status_code == 201
    assert answer.json() == {"count": 1}

test_add()
print("passed")
--- prints
passed
--- text
Do not test only the happy way. Test what a stranger does: no login, wrong data, things of other people, the same request twice.
--- task
make_app builds an API for notes, and it is correct. The header X-User says who asks. Write test_notes(make_app), which uses asserts to test it. The app runs your test with four broken versions: one forgets the login, one shows notes of other people, one accepts an empty text, and one answers 200 in place of 404 for a missing note.
--- start
from fastapi import FastAPI, Header, HTTPException
from fastapi.testclient import TestClient


def make_app(bug=None):
    app = FastAPI()
    notes = {}

    def check(user):
        if not user and bug != "login":
            raise HTTPException(status_code=401, detail="Who are you?")

    @app.post("/notes", status_code=201)
    def create(text: str = "", x_user: str = Header("")):
        check(x_user)
        if not text and bug != "empty":
            raise HTTPException(status_code=400, detail="The text is empty")
        notes[len(notes) + 1] = {"id": len(notes) + 1, "text": text, "owner": x_user}
        return notes[len(notes)]

    @app.get("/notes/{id}")
    def read(id: int, x_user: str = Header("")):
        check(x_user)
        note = notes.get(id)
        if note is None or (note["owner"] != x_user and bug != "owner"):
            if bug == "missing" and note is None:
                return {}
            raise HTTPException(status_code=404, detail="No such note")
        return note

    return app


def test_notes(make_app):
    client = TestClient(make_app())
    answer = client.post("/notes?text=tea", headers={"X-User": "ada"})
    assert answer.status_code == 201


test_notes(make_app)
print("passed")
--- answer
from fastapi import FastAPI, Header, HTTPException
from fastapi.testclient import TestClient


def make_app(bug=None):
    app = FastAPI()
    notes = {}

    def check(user):
        if not user and bug != "login":
            raise HTTPException(status_code=401, detail="Who are you?")

    @app.post("/notes", status_code=201)
    def create(text: str = "", x_user: str = Header("")):
        check(x_user)
        if not text and bug != "empty":
            raise HTTPException(status_code=400, detail="The text is empty")
        notes[len(notes) + 1] = {"id": len(notes) + 1, "text": text, "owner": x_user}
        return notes[len(notes)]

    @app.get("/notes/{id}")
    def read(id: int, x_user: str = Header("")):
        check(x_user)
        note = notes.get(id)
        if note is None or (note["owner"] != x_user and bug != "owner"):
            if bug == "missing" and note is None:
                return {}
            raise HTTPException(status_code=404, detail="No such note")
        return note

    return app


def test_notes(make_app):
    client = TestClient(make_app())
    ada = {"X-User": "ada"}
    answer = client.post("/notes?text=tea", headers=ada)
    assert answer.status_code == 201
    id = answer.json()["id"]
    assert client.get(f"/notes/{id}", headers=ada).json()["text"] == "tea"
    assert client.post("/notes?text=tea").status_code == 401
    assert client.get(f"/notes/{id}", headers={"X-User": "bo"}).status_code == 404
    assert client.post("/notes?text=", headers=ada).status_code == 400
    assert client.get("/notes/999", headers=ada).status_code == 404


test_notes(make_app)
print("passed")
--- check The correct API passes
test_notes(lambda: make_app())
return True
> One of your asserts asks for something that the API does not promise.
--- check It catches the missing login
try: test_notes(lambda: make_app('login'))
except AssertionError: return True
return False
> Send a request without the header, and expect a 401.
--- check It catches notes of other people
try: test_notes(lambda: make_app('owner'))
except AssertionError: return True
return False
> Create a note as ada, read it as bo, and expect a 404.
--- check It catches an empty text
try: test_notes(lambda: make_app('empty'))
except AssertionError: return True
return False
> Post a note without a text, and expect a 400.
--- check It catches a missing note
try: test_notes(lambda: make_app('missing'))
except AssertionError: return True
return False
> Read a note with an id that does not exist.
--- hint
Write one assert for each of the four bugs.
--- hint
`assert client.post("/notes?text=tea").status_code == 401` is the one for the login.
--- hint
`assert client.get("/notes/1", headers={"X-User": "bo"}).status_code == 404` finds the second bug.
"""#)
}
