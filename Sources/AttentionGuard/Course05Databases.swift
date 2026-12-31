extension Course {
    static let databases = chapter("Databases", #"""
=== sql | Remember it
--- text
Variables are gone when a program stops. A **database** keeps the data. You speak to it in **SQL**. SQLite is a small database that comes with Python.
--- code
import sqlite3

db = sqlite3.connect(":memory:")
db.execute("CREATE TABLE books (id INTEGER PRIMARY KEY, title TEXT)")
db.execute("INSERT INTO books (title) VALUES (?)", ("Dune",))
print(db.execute("SELECT id, title FROM books").fetchall())
--- prints
[(1, 'Dune')]
--- text
`INSERT` adds a row, `SELECT` reads rows, and `WHERE` keeps only some. `fetchall` gives a list, and `fetchone` gives one row or `None`.
Look at the `?`. Never put a value into SQL with an f-string. A person could type a piece of SQL as their name, and delete your table. This attack is called **SQL injection**. With `?`, the database treats the value only as data.
`("Dune",)` has a comma, because it is a list of values with only one in it. Such a fixed list is called a tuple.
--- task
Write add_user(db, name), which adds a row and returns its id. cursor.lastrowid has the id. Then write find_user(db, name), which returns {"id": ..., "name": ...}, or None if there is no such user.
--- start
import sqlite3


def connect():
    db = sqlite3.connect(":memory:")
    db.execute("CREATE TABLE users (id INTEGER PRIMARY KEY, name TEXT)")
    return db


def add_user(db, name):
    cursor = db.execute("...")
    return cursor.lastrowid


def find_user(db, name):
    pass


db = connect()
--- answer
import sqlite3


def connect():
    db = sqlite3.connect(":memory:")
    db.execute("CREATE TABLE users (id INTEGER PRIMARY KEY, name TEXT)")
    return db


def add_user(db, name):
    cursor = db.execute("INSERT INTO users (name) VALUES (?)", (name,))
    return cursor.lastrowid


def find_user(db, name):
    row = db.execute("SELECT id, name FROM users WHERE name = ?", (name,)).fetchone()
    if row is None:
        return None
    return {"id": row[0], "name": row[1]}


db = connect()
add_user(db, "Ada")
print(find_user(db, "Ada"))
--- check add_user gives new ids
d = connect()
return add_user(d, 'Ada') == 1 and add_user(d, 'Bo') == 2
> The SQL is INSERT INTO users (name) VALUES (?), and the second value of execute is (name,).
--- check find_user finds the row
d = connect()
add_user(d, 'Ada')
add_user(d, 'Bo')
return find_user(d, 'Bo') == {'id': 2, 'name': 'Bo'}
> Use SELECT with WHERE name = ?, and fetchone. A row is a tuple, so row[0] is the id.
--- check Nobody gives None
return find_user(connect(), 'Zed') is None
> fetchone gives None without a row. Check that before you use row[0].
--- check Dangerous names are only names
d = connect()
bad = "x'; DROP TABLE users; --"
add_user(d, bad)
return (find_user(d, bad) or {}).get('name') == bad and find_user(d, "' OR '1'='1") is None
> Use ? in both functions, and no f-string.
--- hint
Copy the INSERT line of the lesson, and change the table and the column.
--- hint
`db.execute("SELECT id, name FROM users WHERE name = ?", (name,)).fetchone()`
--- hint
Then `if row is None: return None`, and at the end `return {"id": row[0], "name": row[1]}`.
=== joins | Tables that belong together
--- text
You do not write the name of the author into each book. You write the author's id. This number points to a row in another table, and is called a **foreign key**. So each fact stands in one place only.

`JOIN` puts the rows together again.
--- code
import sqlite3

db = sqlite3.connect(":memory:")
db.executescript("""
CREATE TABLE authors (id INTEGER PRIMARY KEY, name TEXT);
CREATE TABLE books (id INTEGER PRIMARY KEY, title TEXT, author_id INTEGER);
INSERT INTO authors VALUES (1, 'Herbert'), (2, 'Le Guin');
INSERT INTO books VALUES (1, 'Dune', 1);
""")
print(db.execute("""
    SELECT books.title, authors.name FROM books
    JOIN authors ON authors.id = books.author_id
""").fetchall())
--- prints
[('Dune', 'Herbert')]
--- text
A normal `JOIN` keeps only rows with a partner. Le Guin has no book here, so she would not show. A `LEFT JOIN` keeps all rows of the first table, and gives `None` where nothing fits.

`ORDER BY` sorts, and `LIMIT` takes only the first ones. Without `ORDER BY`, the order is not fixed.
--- task
There are the tables users (id, name) and orders (id, user_id, total). Write orders_of(db, name), which returns the totals of a person as a list of numbers, the largest first. Then write without_orders(db), which returns the names of the users without any order, from A to Z.
--- start
import sqlite3


def orders_of(db, name):
    rows = db.execute("SELECT total FROM orders").fetchall()
    return [row[0] for row in rows]


def without_orders(db):
    pass


def example():
    db = sqlite3.connect(":memory:")
    db.executescript("""
    CREATE TABLE users (id INTEGER PRIMARY KEY, name TEXT);
    CREATE TABLE orders (id INTEGER PRIMARY KEY, user_id INTEGER, total INTEGER);
    INSERT INTO users VALUES (1, 'Zoe'), (2, 'Ada'), (3, 'Bo');
    INSERT INTO orders VALUES (1, 2, 30), (2, 2, 70);
    """)
    return db


print(orders_of(example(), "Ada"))
print(without_orders(example()))
--- answer
import sqlite3


def orders_of(db, name):
    rows = db.execute("""
        SELECT orders.total FROM orders
        JOIN users ON users.id = orders.user_id
        WHERE users.name = ?
        ORDER BY orders.total DESC
    """, (name,)).fetchall()
    return [row[0] for row in rows]


def without_orders(db):
    rows = db.execute("""
        SELECT users.name FROM users
        LEFT JOIN orders ON orders.user_id = users.id
        WHERE orders.id IS NULL
        ORDER BY users.name
    """).fetchall()
    return [row[0] for row in rows]


def example():
    db = sqlite3.connect(":memory:")
    db.executescript("""
    CREATE TABLE users (id INTEGER PRIMARY KEY, name TEXT);
    CREATE TABLE orders (id INTEGER PRIMARY KEY, user_id INTEGER, total INTEGER);
    INSERT INTO users VALUES (1, 'Zoe'), (2, 'Ada'), (3, 'Bo');
    INSERT INTO orders VALUES (1, 2, 30), (2, 2, 70);
    """)
    return db


print(orders_of(example(), "Ada"))
print(without_orders(example()))
--- check The orders of one person, largest first
d = example()
d.execute("INSERT INTO orders VALUES (3, 1, 99)")
return orders_of(d, 'Ada') == [70, 30] and orders_of(d, 'Zoe') == [99]
> Join the users, keep one name with WHERE, and sort with ORDER BY ... DESC.
--- check Nobody gives an empty list
return orders_of(example(), 'Nobody') == []
> Use a ? for the name.
--- check Users without orders, A to Z
return without_orders(example()) == ['Bo', 'Zoe']
> A LEFT JOIN gives NULL where nothing fits. In SQL, you ask for it with IS NULL.
--- hint
The connection is `JOIN users ON users.id = orders.user_id`.
--- hint
Add `WHERE users.name = ?` and `ORDER BY orders.total DESC`.
--- hint
For the second one: `FROM users LEFT JOIN orders ON orders.user_id = users.id WHERE orders.id IS NULL`.
=== groupby | Let the database count
--- text
Do not fetch a million rows to add them up in Python. The database can do it next to the data, and send you one number.

`COUNT`, `SUM`, `AVG`, `MIN` and `MAX` calculate over rows. `GROUP BY` makes one result for each group.
--- code
import sqlite3

db = sqlite3.connect(":memory:")
db.execute("CREATE TABLE sales (city TEXT, amount INTEGER)")
db.executemany("INSERT INTO sales VALUES (?, ?)", [("Oslo", 5), ("Oslo", 7), ("Rome", 3)])
print(db.execute("SELECT city, COUNT(*), SUM(amount) FROM sales GROUP BY city ORDER BY city").fetchall())
--- prints
[('Oslo', 2, 12), ('Rome', 1, 3)]
--- text
`WHERE` drops rows before they are grouped. `HAVING` drops groups after that. `AS` gives a column a name.

`SUM` over no rows gives NULL. `COALESCE(SUM(amount), 0)` turns that into 0.
--- task
The table sales has city, amount and status. Write top_cities(db, minimum), which returns a list of (city, sum) for paid sales only. Keep the cities with a sum of at least minimum, and put the largest sum first. Then write total(db, city), the sum of all paid sales in a city, and 0 if there are none.
--- start
import sqlite3


def top_cities(db, minimum):
    return db.execute("SELECT city, SUM(amount) FROM sales GROUP BY city").fetchall()


def total(db, city):
    pass


def example():
    db = sqlite3.connect(":memory:")
    db.execute("CREATE TABLE sales (city TEXT, amount INTEGER, status TEXT)")
    db.executemany("INSERT INTO sales VALUES (?, ?, ?)", [
        ("Oslo", 5, "paid"), ("Oslo", 7, "paid"), ("Rome", 30, "paid"),
        ("Rome", 90, "refunded"), ("Bern", 2, "paid"),
    ])
    return db


print(top_cities(example(), 10))
print(total(example(), "Oslo"))
--- answer
import sqlite3


def top_cities(db, minimum):
    return db.execute("""
        SELECT city, SUM(amount) AS total FROM sales
        WHERE status = 'paid'
        GROUP BY city
        HAVING total >= ?
        ORDER BY total DESC
    """, (minimum,)).fetchall()


def total(db, city):
    row = db.execute("SELECT COALESCE(SUM(amount), 0) FROM sales WHERE city = ? AND status = 'paid'", (city,)).fetchone()
    return row[0]


def example():
    db = sqlite3.connect(":memory:")
    db.execute("CREATE TABLE sales (city TEXT, amount INTEGER, status TEXT)")
    db.executemany("INSERT INTO sales VALUES (?, ?, ?)", [
        ("Oslo", 5, "paid"), ("Oslo", 7, "paid"), ("Rome", 30, "paid"),
        ("Rome", 90, "refunded"), ("Bern", 2, "paid"),
    ])
    return db


print(top_cities(example(), 10))
print(total(example(), "Oslo"))
--- check Only paid sales count
return dict(top_cities(example(), 0)) == {'Oslo': 12, 'Rome': 30, 'Bern': 2}
> WHERE status = 'paid' stands before GROUP BY.
--- check Small cities are gone, and the largest is first
return top_cities(example(), 12) == [('Rome', 30), ('Oslo', 12)]
> HAVING works on groups. It stands after GROUP BY and before ORDER BY.
--- check total works for one city
return total(example(), 'Rome') == 30 and total(example(), 'Oslo') == 12
> Use two conditions with AND.
--- check No sales give 0
return total(example(), 'Paris') == 0 and total(example(), 'Paris') is not None
> COALESCE(SUM(amount), 0) replaces NULL.
--- hint
The order in SQL is fixed: SELECT, FROM, WHERE, GROUP BY, HAVING, ORDER BY.
--- hint
`SUM(amount) AS total` gives the sum a name. Then you can write `HAVING total >= ?`.
--- hint
`SELECT COALESCE(SUM(amount), 0) FROM sales WHERE city = ? AND status = 'paid'`
=== constraints | Rules that always hold
--- text
Your code checks that an email is new, and then adds the user. But two requests at the same moment can both see "new", and both add. So the last guard must be the database itself.

`NOT NULL` wants a value, `UNIQUE` allows it only once, `CHECK` tests a condition, and `REFERENCES` wants that the other row exists. If a rule breaks, Python raises `sqlite3.IntegrityError`.
--- code
import sqlite3

db = sqlite3.connect(":memory:")
db.execute("CREATE TABLE users (id INTEGER PRIMARY KEY, email TEXT NOT NULL UNIQUE)")
db.execute("INSERT INTO users (email) VALUES (?)", ("a@b.co",))
try:
    db.execute("INSERT INTO users (email) VALUES (?)", ("a@b.co",))
except sqlite3.IntegrityError as error:
    print(error)
--- prints
UNIQUE constraint failed: users.email
--- text
SQLite checks foreign keys only after `PRAGMA foreign_keys = ON`. PostgreSQL, the usual choice for a server, always does.

The rule of experts: check in the code for good messages, and in the database for the truth.
--- task
Write the SQL in SCHEMA. users has id, and an email that is required and unique. orders has id, a user_id that is required and points to a user, and a total that is required and more than 0. Then write add_user(db, email), which returns the new id, or None if the email is taken. Do not look for the email first. Catch the error.
--- start
import sqlite3

SCHEMA = """
CREATE TABLE users (id INTEGER PRIMARY KEY, email TEXT);
CREATE TABLE orders (id INTEGER PRIMARY KEY, user_id INTEGER, total INTEGER);
"""


def connect():
    db = sqlite3.connect(":memory:")
    db.execute("PRAGMA foreign_keys = ON")
    db.executescript(SCHEMA)
    return db


def add_user(db, email):
    pass


db = connect()
print(add_user(db, "a@b.co"))
print(add_user(db, "a@b.co"))
--- answer
import sqlite3

SCHEMA = """
CREATE TABLE users (id INTEGER PRIMARY KEY, email TEXT NOT NULL UNIQUE);
CREATE TABLE orders (
    id INTEGER PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES users (id),
    total INTEGER NOT NULL CHECK (total > 0)
);
"""


def connect():
    db = sqlite3.connect(":memory:")
    db.execute("PRAGMA foreign_keys = ON")
    db.executescript(SCHEMA)
    return db


def add_user(db, email):
    try:
        return db.execute("INSERT INTO users (email) VALUES (?)", (email,)).lastrowid
    except sqlite3.IntegrityError:
        return None


db = connect()
print(add_user(db, "a@b.co"))
print(add_user(db, "a@b.co"))
--- check A taken email gives None
d = connect()
return add_user(d, 'x') == 1 and add_user(d, 'x') is None and add_user(d, 'y') is not None
> Put the INSERT into a try, and catch sqlite3.IntegrityError.
--- check The database refuses bad users
d = connect()
def refused(sql):
    try: d.execute(sql)
    except sqlite3.IntegrityError: return True
    return False
d.execute("INSERT INTO users (email) VALUES ('q')")
return refused("INSERT INTO users (email) VALUES (NULL)") and refused("INSERT INTO users (email) VALUES ('q')")
> Write NOT NULL UNIQUE after the type of email.
--- check The database refuses bad orders
d = connect()
def refused(sql):
    try: d.execute(sql)
    except sqlite3.IntegrityError: return True
    return False
d.execute("INSERT INTO users (id, email) VALUES (1, 'q')")
d.execute("INSERT INTO orders (user_id, total) VALUES (1, 5)")
return refused("INSERT INTO orders (user_id, total) VALUES (9, 5)") and refused("INSERT INTO orders (user_id, total) VALUES (1, 0)") and refused("INSERT INTO orders (user_id, total) VALUES (1, NULL)") and refused("INSERT INTO orders (user_id, total) VALUES (NULL, 5)")
> There are three rules: REFERENCES users (id), CHECK (total > 0), and NOT NULL for both columns.
--- hint
Rules stand after the type of a column, without commas between them.
--- hint
`user_id INTEGER NOT NULL REFERENCES users (id)`
--- hint
`total INTEGER NOT NULL CHECK (total > 0)`
=== transactions | All or nothing
--- text
Move 50 from Ada to Bo: take it from one row, and add it to another. If the server dies between the two, 50 are gone. A **transaction** ties steps together. Either all of them happen, or none.

In Python, `with db:` does this. At the end it saves everything, which is called **commit**. If an error leaves the block, it takes everything back, which is called **rollback**.
--- code
import sqlite3

db = sqlite3.connect(":memory:")
db.execute("CREATE TABLE notes (text TEXT)")
try:
    with db:
        db.execute("INSERT INTO notes VALUES ('one')")
        raise RuntimeError("power cut")
except RuntimeError:
    pass
print(db.execute("SELECT COUNT(*) FROM notes").fetchone())
--- prints
(0,)
--- text
An `UPDATE` changes rows. `cursor.rowcount` says how many. This gives you a strong trick: put the condition into the update itself. `UPDATE ... SET money = money - 50 WHERE name = 'ada' AND money >= 50` cannot go below zero, even with two requests at once. If rowcount is 0, there was not enough.
--- task
Write transfer(db, source, target, amount) for the table accounts (name, money). It moves the money in one transaction. If the source does not have enough, or one of the names does not exist, it raises a ValueError, and nothing changes.
--- start
import sqlite3


def transfer(db, source, target, amount):
    db.execute("UPDATE accounts SET money = money - ? WHERE name = ?", (amount, source))
    db.execute("UPDATE accounts SET money = money + ? WHERE name = ?", (amount, target))


def example():
    db = sqlite3.connect(":memory:")
    db.execute("CREATE TABLE accounts (name TEXT PRIMARY KEY, money INTEGER)")
    db.execute("INSERT INTO accounts VALUES ('ada', 100), ('bo', 0)")
    db.commit()
    return db


def show(db):
    return dict(db.execute("SELECT name, money FROM accounts"))


db = example()
transfer(db, "ada", "bo", 30)
print(show(db))
--- answer
import sqlite3


def transfer(db, source, target, amount):
    with db:
        taken = db.execute(
            "UPDATE accounts SET money = money - ? WHERE name = ? AND money >= ?",
            (amount, source, amount),
        )
        if taken.rowcount == 0:
            raise ValueError("Not enough money, or no such account")
        given = db.execute("UPDATE accounts SET money = money + ? WHERE name = ?", (amount, target))
        if given.rowcount == 0:
            raise ValueError("No such account")


def example():
    db = sqlite3.connect(":memory:")
    db.execute("CREATE TABLE accounts (name TEXT PRIMARY KEY, money INTEGER)")
    db.execute("INSERT INTO accounts VALUES ('ada', 100), ('bo', 0)")
    db.commit()
    return db


def show(db):
    return dict(db.execute("SELECT name, money FROM accounts"))


db = example()
transfer(db, "ada", "bo", 30)
print(show(db))
--- check A good transfer is saved
d = example()
transfer(d, 'ada', 'bo', 100)
d.rollback()
return show(d) == {'ada': 0, 'bo': 100}
> with db: commits at the end of the block.
--- check Too little money changes nothing
d = example()
try: transfer(d, 'ada', 'bo', 101)
except ValueError: return show(d) == {'ada': 100, 'bo': 0}
return False
> Add AND money >= ? to the first UPDATE, and look at rowcount.
--- check An unknown target gives the money back
d = example()
try: transfer(d, 'ada', 'nobody', 10)
except ValueError: return show(d) == {'ada': 100, 'bo': 0}
return False
> The second UPDATE changes 0 rows. Raise inside of the with block, so that it rolls back.
--- check An unknown source is refused
return raises('transfer(example(), "nobody", "bo", 1)', ValueError)
> No row fits, so rowcount is 0.
--- hint
Put everything into `with db:`.
--- hint
Keep the result of execute: `taken = db.execute(...)`. Then ask `if taken.rowcount == 0: raise ValueError(...)`.
--- hint
Do the same for the second UPDATE. The error must leave the with block.
=== indexes | Find it fast
--- text
To find one email in a million users, a database reads all rows, unless there is an **index**. An index is a sorted list on the side, like the one at the end of a book. You know the idea from the binary search.

`EXPLAIN QUERY PLAN` tells you what the database will do. `SCAN` means that it reads everything. `SEARCH` means that it uses an index.
--- code
import sqlite3

db = sqlite3.connect(":memory:")
db.execute("CREATE TABLE users (id INTEGER PRIMARY KEY, email TEXT)")
plan = "EXPLAIN QUERY PLAN SELECT * FROM users WHERE email = 'x'"
print("SCAN" in db.execute(plan).fetchone()[3])
db.execute("CREATE INDEX users_email ON users (email)")
print("SEARCH" in db.execute(plan).fetchone()[3])
--- prints
True
True
--- text
An index costs space, and makes each write a little slower. So make one for the questions that you ask often, and not for each column.

An index can have two columns. The order matters: `(user_id, created)` helps to find a user, and to sort by date inside of that. It does not help to find a date alone. And a function around a column, such as `lower(email)`, makes a normal index useless.
--- task
The app often asks three things. All open tasks of a project. The newest tasks of a user, sorted by date. A task by its public code, which is unique. Write the SQL in INDEXES, with at most three indexes, so that no question needs a SCAN, and the second one needs no extra sorting.
--- start
import sqlite3

QUESTIONS = [
    "SELECT * FROM tasks WHERE project_id = 1 AND status = 'open'",
    "SELECT * FROM tasks WHERE user_id = 1 ORDER BY created DESC LIMIT 10",
    "SELECT * FROM tasks WHERE code = 'abc'",
]

INDEXES = """
"""


def plans():
    db = sqlite3.connect(":memory:")
    db.execute("CREATE TABLE tasks (id INTEGER PRIMARY KEY, code TEXT, project_id INTEGER, user_id INTEGER, status TEXT, created TEXT)")
    db.executescript(INDEXES)
    return [" / ".join(row[3] for row in db.execute("EXPLAIN QUERY PLAN " + question)) for question in QUESTIONS]


for plan in plans():
    print(plan)
--- answer
import sqlite3

QUESTIONS = [
    "SELECT * FROM tasks WHERE project_id = 1 AND status = 'open'",
    "SELECT * FROM tasks WHERE user_id = 1 ORDER BY created DESC LIMIT 10",
    "SELECT * FROM tasks WHERE code = 'abc'",
]

INDEXES = """
CREATE INDEX tasks_project ON tasks (project_id, status);
CREATE INDEX tasks_user ON tasks (user_id, created);
CREATE UNIQUE INDEX tasks_code ON tasks (code);
"""


def plans():
    db = sqlite3.connect(":memory:")
    db.execute("CREATE TABLE tasks (id INTEGER PRIMARY KEY, code TEXT, project_id INTEGER, user_id INTEGER, status TEXT, created TEXT)")
    db.executescript(INDEXES)
    return [" / ".join(row[3] for row in db.execute("EXPLAIN QUERY PLAN " + question)) for question in QUESTIONS]


for plan in plans():
    print(plan)
--- check The first question uses both columns
return 'SEARCH' in plans()[0] and 'project_id=?' in plans()[0] and 'status=?' in plans()[0]
> One index with the two columns project_id and status.
--- check The second question needs no sorting
return 'SEARCH' in plans()[1] and 'TEMP B-TREE' not in plans()[1]
> Put the column to find first, and the column to sort second.
--- check The code is unique
d = sqlite3.connect(':memory:')
d.execute("CREATE TABLE tasks (id INTEGER PRIMARY KEY, code TEXT, project_id INTEGER, user_id INTEGER, status TEXT, created TEXT)")
d.executescript(INDEXES)
d.execute("INSERT INTO tasks (code) VALUES ('a')")
try: d.execute("INSERT INTO tasks (code) VALUES ('a')")
except sqlite3.IntegrityError: return 'SEARCH' in plans()[2]
return False
> CREATE UNIQUE INDEX makes it fast, and also guards the rule.
--- check There are at most three
return 1 <= INDEXES.upper().count('CREATE ') <= 3
> One index can serve one question. You need no more.
--- hint
The form is `CREATE INDEX name ON table (column, column);`.
--- hint
`CREATE INDEX tasks_user ON tasks (user_id, created);` helps the second question.
--- hint
For the code: `CREATE UNIQUE INDEX tasks_code ON tasks (code);`.
=== migrations | Change it safely
--- text
Your app is live, and now users need a phone number. You cannot start with a new table, because the data is there. A **migration** is a small numbered step that changes the database. Each step runs once, in order, on every machine.

The database itself remembers which steps are done. SQLite has a number for this.
--- code
import sqlite3

db = sqlite3.connect(":memory:")
print(db.execute("PRAGMA user_version").fetchone()[0])
db.execute("PRAGMA user_version = 3")
print(db.execute("PRAGMA user_version").fetchone()[0])
--- prints
0
3
--- text
Rules from practice: never change an old migration, but write a new one. Make small steps. And let old and new code work at the same time: first add the column, then use it, and only much later remove the old one.

In real projects, a tool such as Alembic does this work.
--- task
Write migrate(db, steps). steps is a list of SQL texts. Run only the steps that did not run yet, in order, and store the new version after each one. Return how many ran. If a step fails, raise its error. The steps before it stay done, so a second run continues at the failed one. PRAGMA does not accept a ?, so use an f-string with your own number.
--- start
import sqlite3

STEPS = [
    "CREATE TABLE users (id INTEGER PRIMARY KEY, name TEXT)",
    "ALTER TABLE users ADD COLUMN phone TEXT",
]


def migrate(db, steps):
    for step in steps:
        db.execute(step)
    return len(steps)


db = sqlite3.connect(":memory:")
print(migrate(db, STEPS))
--- answer
import sqlite3

STEPS = [
    "CREATE TABLE users (id INTEGER PRIMARY KEY, name TEXT)",
    "ALTER TABLE users ADD COLUMN phone TEXT",
]


def migrate(db, steps):
    version = db.execute("PRAGMA user_version").fetchone()[0]
    count = 0
    for number, step in enumerate(steps, start=1):
        if number <= version:
            continue
        db.execute(step)
        db.execute(f"PRAGMA user_version = {number}")
        count += 1
    return count


db = sqlite3.connect(":memory:")
print(migrate(db, STEPS))
--- check All steps run on a new database
d = sqlite3.connect(':memory:')
n = migrate(d, STEPS)
d.execute("INSERT INTO users (name, phone) VALUES ('a', '1')")
return n == 2 and d.execute('PRAGMA user_version').fetchone()[0] == 2
> Store the version after each step.
--- check A second run does nothing
d = sqlite3.connect(':memory:')
migrate(d, STEPS)
return migrate(d, STEPS) == 0
> Read the version at the start, and skip the steps up to it.
--- check Only new steps run
d = sqlite3.connect(':memory:')
migrate(d, STEPS[:1])
return migrate(d, STEPS) == 1 and migrate(d, STEPS + ['CREATE TABLE x (id)']) == 1
> Count the steps from 1. A step with a number above the version is new.
--- check After an error it continues at the right place
d = sqlite3.connect(':memory:')
try: migrate(d, [STEPS[0], 'BROKEN', STEPS[1]])
except sqlite3.Error: pass
else: return False
return d.execute('PRAGMA user_version').fetchone()[0] == 1 and migrate(d, STEPS) == 1
> Write the version directly after each step, and not at the end of the loop.
--- hint
`version = db.execute("PRAGMA user_version").fetchone()[0]`
--- hint
Use `enumerate(steps, start=1)`. `continue` jumps to the next round of a loop.
--- hint
After each step: `db.execute(f"PRAGMA user_version = {number}")`.
=== nplusone | A hundred little trips
--- text
This is the most common reason for a slow backend. You load 100 posts with one query. Then, for each post, you load its author. That makes 101 trips to the database. It is called the **N+1 problem**.

Each trip is short, but on a real network 100 of them take a second. Load everything in one or two trips instead.
--- code
ids = [3, 7, 9]
marks = ", ".join("?" for _ in ids)
print(f"SELECT * FROM users WHERE id IN ({marks})")
--- prints
SELECT * FROM users WHERE id IN (?, ?, ?)
--- text
`IN` finds many rows at once. You need one `?` for each value. The f-string is safe here, because it puts only question marks into the SQL. The values still go separately.
--- task
posts_with_authors works, but needs one query for each post. Make it work with at most two queries, for any number of posts. Keep the result the same. No posts must give an empty list.
--- start
import sqlite3


def posts_with_authors(db):
    result = []
    for id, title, author_id in db.execute("SELECT id, title, author_id FROM posts ORDER BY id").fetchall():
        name = db.execute("SELECT name FROM users WHERE id = ?", (author_id,)).fetchone()[0]
        result.append({"title": title, "author": name})
    return result


def example():
    db = sqlite3.connect(":memory:")
    db.executescript("""
    CREATE TABLE users (id INTEGER PRIMARY KEY, name TEXT);
    CREATE TABLE posts (id INTEGER PRIMARY KEY, title TEXT, author_id INTEGER);
    INSERT INTO users VALUES (1, 'Ada'), (2, 'Bo');
    INSERT INTO posts VALUES (1, 'Tea', 2), (2, 'Bread', 1), (3, 'Rain', 2);
    """)
    return db


queries = []
db = example()
db.set_trace_callback(queries.append)
print(posts_with_authors(db))
print(len(queries), "queries")
--- answer
import sqlite3


def posts_with_authors(db):
    rows = db.execute("""
        SELECT posts.title, users.name FROM posts
        JOIN users ON users.id = posts.author_id
        ORDER BY posts.id
    """).fetchall()
    return [{"title": title, "author": name} for title, name in rows]


def example():
    db = sqlite3.connect(":memory:")
    db.executescript("""
    CREATE TABLE users (id INTEGER PRIMARY KEY, name TEXT);
    CREATE TABLE posts (id INTEGER PRIMARY KEY, title TEXT, author_id INTEGER);
    INSERT INTO users VALUES (1, 'Ada'), (2, 'Bo');
    INSERT INTO posts VALUES (1, 'Tea', 2), (2, 'Bread', 1), (3, 'Rain', 2);
    """)
    return db


queries = []
db = example()
db.set_trace_callback(queries.append)
print(posts_with_authors(db))
print(len(queries), "queries")
--- check The result is the same
return posts_with_authors(example()) == [{'title': 'Tea', 'author': 'Bo'}, {'title': 'Bread', 'author': 'Ada'}, {'title': 'Rain', 'author': 'Bo'}]
> Keep the order by the id of the post.
--- check Two queries are enough
d, q = example(), []
d.set_trace_callback(q.append)
posts_with_authors(d)
return len(q) <= 2
> A query must not stand in a loop. A JOIN needs only one.
--- check No posts give an empty list
d = example()
d.execute('DELETE FROM posts')
return posts_with_authors(d) == []
> With no rows, the loop does not run.
--- hint
There are two ways: one JOIN, or a second query with IN and a dictionary.
--- hint
`SELECT posts.title, users.name FROM posts JOIN users ON users.id = posts.author_id ORDER BY posts.id`
--- hint
Then build the list: `[{"title": title, "author": name} for title, name in rows]`.
=== upsert | Add or change
--- text
Sometimes you want: "if it is there, change it; if not, add it". People call this an **upsert**. With a SELECT first, two requests at once can break it. The database can do both in one step.
--- code
import sqlite3

db = sqlite3.connect(":memory:")
db.execute("CREATE TABLE stock (item TEXT PRIMARY KEY, count INTEGER)")
sql = """
INSERT INTO stock VALUES (?, ?)
ON CONFLICT (item) DO UPDATE SET count = count + excluded.count
"""
db.execute(sql, ("tea", 5))
db.execute(sql, ("tea", 2))
print(db.execute("SELECT * FROM stock").fetchall())
--- prints
[('tea', 7)]
--- text
`excluded` is the row that could not go in. `DO NOTHING` skips it instead. PostgreSQL uses the same words.

`ON CONFLICT` needs a rule that can break, so the column must be a primary key or unique.
--- task
Count the visits of each page for each day. Write the SCHEMA for the table visits (page, day, count), in which a page and a day together are unique. Write visit(db, page, day), which adds one visit with a single SQL statement. Write top(db, day), which returns a list of (page, count) for that day, the most visited first, and then by page.
--- start
import sqlite3

SCHEMA = "CREATE TABLE visits (page TEXT, day TEXT, count INTEGER)"


def visit(db, page, day):
    db.execute("INSERT INTO visits VALUES (?, ?, 1)", (page, day))


def top(db, day):
    pass


db = sqlite3.connect(":memory:")
db.execute(SCHEMA)
visit(db, "/home", "2027-01-05")
visit(db, "/home", "2027-01-05")
print(top(db, "2027-01-05"))
--- answer
import sqlite3

SCHEMA = "CREATE TABLE visits (page TEXT, day TEXT, count INTEGER, PRIMARY KEY (page, day))"


def visit(db, page, day):
    db.execute("""
        INSERT INTO visits VALUES (?, ?, 1)
        ON CONFLICT (page, day) DO UPDATE SET count = count + 1
    """, (page, day))


def top(db, day):
    return db.execute("SELECT page, count FROM visits WHERE day = ? ORDER BY count DESC, page", (day,)).fetchall()


db = sqlite3.connect(":memory:")
db.execute(SCHEMA)
visit(db, "/home", "2027-01-05")
visit(db, "/home", "2027-01-05")
print(top(db, "2027-01-05"))
--- check Visits count up in one row
d = sqlite3.connect(':memory:')
d.execute(SCHEMA)
for _ in range(3): visit(d, '/a', 'mon')
return d.execute('SELECT * FROM visits').fetchall() == [('/a', 'mon', 3)]
> Write PRIMARY KEY (page, day) at the end of the table. Then use ON CONFLICT (page, day).
--- check Each day has its own count
d = sqlite3.connect(':memory:')
d.execute(SCHEMA)
visit(d, '/a', 'mon')
visit(d, '/a', 'tue')
return d.execute('SELECT COUNT(*) FROM visits').fetchone()[0] == 2
> The key must have both columns.
--- check visit needs one statement
d, q = sqlite3.connect(':memory:'), []
d.execute(SCHEMA)
visit(d, '/a', 'mon')
d.set_trace_callback(lambda s: q.append(s) if s.strip().upper()[:6] in ('SELECT', 'INSERT', 'UPDATE') else None)
visit(d, '/a', 'mon')
return len(q) == 1
> Do not SELECT first. ON CONFLICT does both.
--- check top sorts correctly
d = sqlite3.connect(':memory:')
d.execute(SCHEMA)
for p in ['/b', '/a', '/c', '/c']: visit(d, p, 'mon')
visit(d, '/z', 'tue')
return top(d, 'mon') == [('/c', 2), ('/a', 1), ('/b', 1)]
> ORDER BY can have two columns with a comma: count DESC, page.
--- hint
A key over two columns stands at the end: `PRIMARY KEY (page, day)`.
--- hint
`ON CONFLICT (page, day) DO UPDATE SET count = count + 1`
--- hint
`SELECT page, count FROM visits WHERE day = ? ORDER BY count DESC, page`
=== repository | One door to the data
--- text
If SQL stands everywhere in your code, each change of a table hurts in twenty places. So put it behind one class, with methods that speak the language of your app. This is called a **repository**.

`row_factory` makes the rows nicer: you can use names in place of numbers.
--- code
import sqlite3

db = sqlite3.connect(":memory:")
db.row_factory = sqlite3.Row
row = db.execute("SELECT 1 AS id, 'Ada' AS name").fetchone()
print(row["name"])
print(dict(row))
--- prints
Ada
{'id': 1, 'name': 'Ada'}
--- text
The rest of the app gets objects, and never sees SQL. In a test, you can give it a fake repository with a dictionary inside.

An **ORM** such as SQLAlchemy builds such objects for you. It is a great tool when you know the SQL below it. And you do.
--- task
Write NoteRepository. add(text) stores a note and returns a Note. get(id) returns a Note or None. search(word) returns the Notes that have the word in their text, sorted by id. For this, use LIKE with "%word%" as the value. Each method returns Note objects, and never rows.
--- start
import sqlite3
from dataclasses import dataclass


@dataclass
class Note:
    id: int
    text: str


class NoteRepository:
    def __init__(self, db):
        self.db = db
        db.row_factory = sqlite3.Row
        db.execute("CREATE TABLE IF NOT EXISTS notes (id INTEGER PRIMARY KEY, text TEXT)")

    def add(self, text):
        pass

    def get(self, id):
        pass

    def search(self, word):
        pass


notes = NoteRepository(sqlite3.connect(":memory:"))
print(notes.add("Buy tea"))
--- answer
import sqlite3
from dataclasses import dataclass


@dataclass
class Note:
    id: int
    text: str


class NoteRepository:
    def __init__(self, db):
        self.db = db
        db.row_factory = sqlite3.Row
        db.execute("CREATE TABLE IF NOT EXISTS notes (id INTEGER PRIMARY KEY, text TEXT)")

    def add(self, text):
        cursor = self.db.execute("INSERT INTO notes (text) VALUES (?)", (text,))
        return Note(cursor.lastrowid, text)

    def get(self, id):
        row = self.db.execute("SELECT id, text FROM notes WHERE id = ?", (id,)).fetchone()
        return Note(**dict(row)) if row else None

    def search(self, word):
        rows = self.db.execute("SELECT id, text FROM notes WHERE text LIKE ? ORDER BY id", (f"%{word}%",))
        return [Note(**dict(row)) for row in rows]


notes = NoteRepository(sqlite3.connect(":memory:"))
print(notes.add("Buy tea"))
--- check add returns a Note
n = NoteRepository(sqlite3.connect(':memory:'))
return n.add('A') == Note(1, 'A') and n.add('B') == Note(2, 'B')
> lastrowid has the new id. Build a Note with it.
--- check get finds it, or gives None
n = NoteRepository(sqlite3.connect(':memory:'))
n.add('A')
return n.get(1) == Note(1, 'A') and n.get(2) is None
> Note(**dict(row)) turns a row into a Note. Check for None first.
--- check search finds words
n = NoteRepository(sqlite3.connect(':memory:'))
for t in ['Buy tea', 'Walk', 'Drink tea now']: n.add(t)
return n.search('tea') == [Note(1, 'Buy tea'), Note(3, 'Drink tea now')] and n.search('xyz') == []
> The percent signs belong into the value, and not into the SQL: (f"%{word}%",).
--- hint
In add: `cursor = self.db.execute("INSERT INTO notes (text) VALUES (?)", (text,))`.
--- hint
In get: `return Note(**dict(row)) if row else None`.
--- hint
In search: `WHERE text LIKE ? ORDER BY id`, with the value `(f"%{word}%",)`.
=== keyset | Pages that do not jump
--- text
You know pages with a number. In SQL, that is `LIMIT 20 OFFSET 40`. It has two problems. For page 5000, the database reads and drops 100 000 rows. And if somebody adds a post while you read, every row moves, and you see one twice.

The better way remembers the last row that you saw, and asks for the ones after it. This is a **cursor**, or keyset pagination.
--- code
rows = [9, 8, 7, 5, 4]
last_seen = 7
print([row for row in rows if row < last_seen][:2])
--- prints
[5, 4]
--- text
A trick: ask for one row more than you need. If it comes, there is a next page. You do not need to count.

Large services such as GitHub and Stripe use this form for their APIs.
--- task
Write feed(db, size, after=None) for the table posts (id, title). It returns {"items": [{"id", "title"}], "next": ...}, with the newest id first. next is the id to give as after for the next page, or None if there is no more. Use one query with LIMIT and without OFFSET.
--- start
import sqlite3


def feed(db, size, after=None):
    rows = db.execute("SELECT id, title FROM posts ORDER BY id DESC LIMIT ?", (size,)).fetchall()
    return {"items": [{"id": id, "title": title} for id, title in rows], "next": None}


def example(count):
    db = sqlite3.connect(":memory:")
    db.execute("CREATE TABLE posts (id INTEGER PRIMARY KEY, title TEXT)")
    db.executemany("INSERT INTO posts (title) VALUES (?)", [(f"Post {n}",) for n in range(1, count + 1)])
    return db


print(feed(example(5), 2))
--- answer
import sqlite3


def feed(db, size, after=None):
    if after is None:
        rows = db.execute("SELECT id, title FROM posts ORDER BY id DESC LIMIT ?", (size + 1,)).fetchall()
    else:
        rows = db.execute("SELECT id, title FROM posts WHERE id < ? ORDER BY id DESC LIMIT ?", (after, size + 1)).fetchall()
    has_more = len(rows) > size
    rows = rows[:size]
    return {
        "items": [{"id": id, "title": title} for id, title in rows],
        "next": rows[-1][0] if has_more else None,
    }


def example(count):
    db = sqlite3.connect(":memory:")
    db.execute("CREATE TABLE posts (id INTEGER PRIMARY KEY, title TEXT)")
    db.executemany("INSERT INTO posts (title) VALUES (?)", [(f"Post {n}",) for n in range(1, count + 1)])
    return db


print(feed(example(5), 2))
--- check The first page points to the next
r = feed(example(5), 2)
return [x['id'] for x in r['items']] == [5, 4] and r['next'] == 4
> next is the id of the last row on this page.
--- check You can walk to the end
d, seen, after = example(5), [], None
for _ in range(9):
    r = feed(d, 2, after)
    seen += [x['id'] for x in r['items']]
    after = r['next']
    if after is None: break
return seen == [5, 4, 3, 2, 1]
> With after, add WHERE id < ?.
--- check An exact fit has no next page
return feed(example(4), 4)['next'] is None and feed(example(0), 4) == {'items': [], 'next': None}
> Ask for size + 1 rows. Only if you get more than size, there is a next page.
--- check New posts do not move the page
d = example(5)
after = feed(d, 2)['next']
d.execute("INSERT INTO posts (title) VALUES ('New')")
return [x['id'] for x in feed(d, 2, after)['items']] == [3, 2] and 'OFFSET' not in code.upper()
> Compare with the id, and use no OFFSET.
--- hint
Ask for `size + 1` rows. Then `has_more = len(rows) > size`, and cut the list.
--- hint
There are two queries: one for the first page, and one with `WHERE id < ?`.
--- hint
`"next": rows[-1][0] if has_more else None`
=== versions | Two people, one row
--- text
Ada and Bo open the same page. Ada saves. Then Bo saves the old version with his change, and Ada's work is gone. Nobody gets an error. This is a **lost update**.

One cure is a version number in each row. You read version 3, and when you save, you say: "change it only if it is still version 3".
--- code
import sqlite3

db = sqlite3.connect(":memory:")
db.execute("CREATE TABLE pages (id INTEGER PRIMARY KEY, text TEXT, version INTEGER)")
db.execute("INSERT INTO pages VALUES (1, 'old', 4)")
sql = "UPDATE pages SET text = ?, version = version + 1 WHERE id = ? AND version = ?"
print(db.execute(sql, ("Ada", 1, 4)).rowcount)
print(db.execute(sql, ("Bo", 1, 4)).rowcount)
--- prints
1
0
--- text
This is **optimistic locking**: you hope that nobody disturbs you, and you notice if it happened. The second person gets a 409, and can look at the new version.

When a clash is likely, lock the row before you work with it. PostgreSQL has `SELECT ... FOR UPDATE` for this.
--- task
Write save(db, id, text, version). It returns the new version. If the page does not exist, raise a KeyError. If somebody else saved before, raise a Conflict, whose attribute current is the text that is stored now.
--- start
import sqlite3


class Conflict(Exception):
    def __init__(self, current):
        super().__init__("Somebody else changed this page")
        self.current = current


def save(db, id, text, version):
    db.execute("UPDATE pages SET text = ?, version = version + 1 WHERE id = ?", (text, id))
    return version + 1


def example():
    db = sqlite3.connect(":memory:")
    db.execute("CREATE TABLE pages (id INTEGER PRIMARY KEY, text TEXT, version INTEGER)")
    db.execute("INSERT INTO pages VALUES (1, 'old', 1)")
    return db


print(save(example(), 1, "new", 1))
--- answer
import sqlite3


class Conflict(Exception):
    def __init__(self, current):
        super().__init__("Somebody else changed this page")
        self.current = current


def save(db, id, text, version):
    changed = db.execute(
        "UPDATE pages SET text = ?, version = version + 1 WHERE id = ? AND version = ?",
        (text, id, version),
    )
    if changed.rowcount == 1:
        return version + 1
    row = db.execute("SELECT text FROM pages WHERE id = ?", (id,)).fetchone()
    if row is None:
        raise KeyError(id)
    raise Conflict(row[0])


def example():
    db = sqlite3.connect(":memory:")
    db.execute("CREATE TABLE pages (id INTEGER PRIMARY KEY, text TEXT, version INTEGER)")
    db.execute("INSERT INTO pages VALUES (1, 'old', 1)")
    return db


print(save(example(), 1, "new", 1))
--- check Saving in a row works
d = example()
return save(d, 1, 'a', 1) == 2 and save(d, 1, 'b', 2) == 3 and d.execute('SELECT text, version FROM pages').fetchone() == ('b', 3)
> The version grows by one with each save.
--- check An old version raises a Conflict
d = example()
save(d, 1, 'from Ada', 1)
try: save(d, 1, 'from Bo', 1)
except Conflict as c: return c.current == 'from Ada' and d.execute('SELECT text FROM pages').fetchone()[0] == 'from Ada'
return False
> Add AND version = ? to the UPDATE. If rowcount is 0, read the present text.
--- check A missing page raises a KeyError
return raises('save(example(), 9, "x", 1)', KeyError)
> After an update of 0 rows, look if the page is there at all.
--- hint
Keep the result of the UPDATE, and look at its rowcount.
--- hint
If it is 0, there are two reasons. A SELECT tells you which one it is.
--- hint
`if row is None: raise KeyError(id)`, and after that `raise Conflict(row[0])`.
"""#)
}
