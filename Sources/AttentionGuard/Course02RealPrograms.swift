extension Course {
    static let realPrograms = chapter("Real programs", #"""
=== records | A list of records
--- text
Put the last two ideas together: a list of dictionaries. A database and an API usually give you this.
--- code
tasks = [
    {"title": "Read", "done": True},
    {"title": "Walk", "done": False},
]

for task in tasks:
    if not task["done"]:
        print(task["title"])
--- prints
Walk
--- text
`True` and `False` are Python's words for yes and no. `not` turns one into the other.
There is a short way to build a list: a **list comprehension**. Read it from the middle: for each task, if it is done, take the title.
--- code
tasks = [{"title": "Read", "done": True}, {"title": "Walk", "done": False}]
print([task["title"] for task in tasks if task["done"]])
--- prints
['Read']
--- task
Write active_emails(users), which returns the emails of all users with active set to True. Then write average_age(users), which returns the average age, or 0 for an empty list.
--- start
users = [
    {"email": "ada@example.com", "age": 36, "active": True},
    {"email": "bob@example.com", "age": 20, "active": False},
    {"email": "eve@example.com", "age": 40, "active": True},
]


def active_emails(users):
    pass


def average_age(users):
    pass


print(active_emails(users))
print(average_age(users))
--- answer
users = [
    {"email": "ada@example.com", "age": 36, "active": True},
    {"email": "bob@example.com", "age": 20, "active": False},
    {"email": "eve@example.com", "age": 40, "active": True},
]


def active_emails(users):
    return [user["email"] for user in users if user["active"]]


def average_age(users):
    if not users:
        return 0
    return sum(user["age"] for user in users) / len(users)


print(active_emails(users))
print(average_age(users))
--- check Only active users are in the list
return gives('active_emails(users)', ['ada@example.com', 'eve@example.com'])
> Go through the users, look at active, and collect the email.
--- check The average is correct
return gives('average_age(users)', 32.0)
> Add all the ages, and divide by the number of users.
--- check An empty list does not crash
return gives('active_emails([])', []) and average_age([]) == 0
> Python cannot divide by 0. Handle the empty list before you divide.
--- hint
Both functions go through the same list. A normal for loop is fine for both.
--- hint
The comprehension is `[user["email"] for user in users if user["active"]]`.
--- hint
`if not users: return 0` handles the empty list. `sum(...)` adds numbers, and `len(users)` counts.
=== sorting | Put it in order
--- text
`sorted` gives a new list in order. With `reverse=True`, the largest comes first.
--- code
print(sorted([5, 2, 9]))
print(sorted([5, 2, 9], reverse=True))
--- prints
[2, 5, 9]
[9, 5, 2]
--- text
For records, you must say what to sort by. `key` is a function that gets one item and returns the value to compare. `lambda` writes a small function in one line, without a name.
--- code
people = [{"name": "Bo", "age": 40}, {"name": "Ada", "age": 36}]
by_age = sorted(people, key=lambda person: person["age"])
print(by_age[0]["name"])
--- prints
Ada
--- text
If the key returns a tuple, the second value decides when the first is the same. A minus in front of a number turns the order around.
--- code
words = ["pear", "fig", "kiwi"]
print(sorted(words, key=lambda word: (-len(word), word)))
--- prints
['kiwi', 'pear', 'fig']
--- task
Write leaderboard(players, count). Each player has name and score. Return the names of the best count players. The highest score comes first. With the same score, sort by name from A to Z.
--- start
def leaderboard(players, count):
    ranked = sorted(players, key=lambda player: player["score"])
    return ranked


players = [
    {"name": "Bo", "score": 7},
    {"name": "Ada", "score": 9},
    {"name": "Al", "score": 7},
]
print(leaderboard(players, 2))
--- answer
def leaderboard(players, count):
    ranked = sorted(players, key=lambda player: (-player["score"], player["name"]))
    return [player["name"] for player in ranked[:count]]


players = [
    {"name": "Bo", "score": 7},
    {"name": "Ada", "score": 9},
    {"name": "Al", "score": 7},
]
print(leaderboard(players, 2))
--- check The best comes first
return gives('leaderboard(players, 1)', ['Ada'])
> Return only names, and turn the order around.
--- check The same score sorts by name
return gives('leaderboard(players, 3)', ['Ada', 'Al', 'Bo'])
> reverse=True would also turn the names around. Use a tuple with a minus.
--- check A large count is fine
return gives('leaderboard(players, 10)', ['Ada', 'Al', 'Bo']) and gives('leaderboard([], 3)', [])
> A slice never fails, even when it asks for too much.
--- hint
The key can return two values: `(first, second)`.
--- hint
`key=lambda player: (-player["score"], player["name"])`
--- hint
Then take the names: `[player["name"] for player in ranked[:count]]`.
=== strings | Clean up the input
--- text
People type spaces, capital letters and typos. A backend cleans the text before it uses it.
--- code
raw = "  Ada@Example.COM "
print(raw.strip().lower())
--- prints
ada@example.com
--- text
`strip` takes the spaces off both ends, `lower` makes small letters, `replace` swaps one piece for another, and `split` cuts at a sign. You can chain them with dots.
--- code
print("a, b,c".split(","))
print("-".join(["2027", "01", "15"]))
--- prints
['a', ' b', 'c']
2027-01-15
--- text
`in` asks if one text is inside another: `"@" in email`.
--- task
Write clean_tags(text). It gets tags with commas between them, and returns a list: without spaces around them, in small letters, without empty tags and without repeats. Keep the order.
--- start
def clean_tags(text):
    tags = []
    for part in text.split(","):
        # Clean the part. Add it only if it is new and not empty.
        pass
    return tags


print(clean_tags(" Python, AI ,python,, Backend"))
--- answer
def clean_tags(text):
    tags = []
    for part in text.split(","):
        tag = part.strip().lower()
        if tag and tag not in tags:
            tags.append(tag)
    return tags


print(clean_tags(" Python, AI ,python,, Backend"))
--- check Spaces and capital letters are gone
return gives('clean_tags(" Python, AI ")', ['python', 'ai'])
> Two methods do this: strip and lower.
--- check Empty tags are gone
return gives('clean_tags("a,, ,b")', ['a', 'b']) and gives('clean_tags("")', [])
> Check after strip, because a tag of only spaces becomes empty. An empty text counts as False.
--- check Repeats are gone
return gives('clean_tags("AI, ai ,b,AI")', ['ai', 'b'])
> Clean the tag first, and then ask if it is already in the list.
--- hint
Keep the clean text in a new variable: `tag = part.strip().lower()`.
--- hint
`tag not in tags` is True when the tag is new.
--- hint
`if tag and tag not in tags:` checks both, and then `tags.append(tag)`.
=== arguments | Flexible functions
--- text
A parameter can have a first value. The caller can leave it out, or give it by name. Names make a call easy to read.
--- code
def connect(host, port=5432, secure=True):
    return f"{host}:{port} secure={secure}"

print(connect("db"))
print(connect("db", secure=False))
--- prints
db:5432 secure=True
db:5432 secure=False
--- text
`*names` collects extra values in a tuple. `**options` collects extra names in a dictionary.
--- code
def show(*names, **options):
    print(names, options)

show("a", "b", color="red")
--- prints
('a', 'b') {'color': 'red'}
--- text
Here is a famous trap. The first value is made only once. So a list as a first value is shared between all calls. Use `None`, and make the list inside.
--- code
def add(item, box=[]):
    box.append(item)
    return box

add("a")
print(add("b"))
--- prints
['a', 'b']
--- task
Repair add_tag so that each call without a list starts with a new one. Then write build_query(table, limit=10, **filters). It returns {"table": ..., "limit": ..., "filters": ...}, without the filters that are None.
--- start
def add_tag(tag, tags=[]):
    tags.append(tag)
    return tags


def build_query(table, limit=10, **filters):
    pass


print(add_tag("a"))
print(add_tag("b"))
print(build_query("users", city="Oslo", age=None))
--- answer
def add_tag(tag, tags=None):
    if tags is None:
        tags = []
    tags.append(tag)
    return tags


def build_query(table, limit=10, **filters):
    used = {name: value for name, value in filters.items() if value is not None}
    return {"table": table, "limit": limit, "filters": used}


print(add_tag("a"))
print(add_tag("b"))
print(build_query("users", city="Oslo", age=None))
--- check Each call starts fresh
add_tag('x')
return gives('add_tag("b")', ['b'])
> The list in the def line is made one time only. Use None there.
--- check A list that you give is used
return gives('add_tag("b", ["a"])', ['a', 'b'])
> Make a new list only when tags is None.
--- check build_query has good first values
return gives('build_query("users")', {'table': 'users', 'limit': 10, 'filters': {}})
> filters is already a dictionary.
--- check It drops filters that are None
return gives('build_query("users", limit=5, city="Oslo", age=None, active=False)', {'table': 'users', 'limit': 5, 'filters': {'city': 'Oslo', 'active': False}})
> False is a real value, and it must stay. Ask for is not None.
--- hint
`def add_tag(tag, tags=None):` and then `if tags is None: tags = []`.
--- hint
Go through `filters.items()`, and keep the pairs with a value.
--- hint
A dictionary can also be built in one line: `{name: value for name, value in filters.items() if value is not None}`.
=== grouping | Sort into boxes
--- text
Grouping is one of the most useful patterns: one box for each key, and each record goes into its box.

A `defaultdict(list)` makes an empty list when it sees a new key. So you can append at once.
--- code
from collections import defaultdict

boxes = defaultdict(list)
for word in ["apple", "bean", "avocado"]:
    boxes[word[0]].append(word)
print(dict(boxes))
--- prints
{'a': ['apple', 'avocado'], 'b': ['bean']}
--- text
A `Counter` counts. `most_common` gives the top.
--- code
from collections import Counter

votes = Counter(["tea", "tea", "cake"])
print(votes["tea"])
print(votes.most_common(1))
--- prints
2
[('tea', 2)]
--- text
Both come with Python. Before you write a tool, look if Python has it.
--- task
Write spending(payments). Each payment has person and amount. Return a normal dictionary with the sum for each person. Then write busiest(payments), which returns the name of the person with the most payments (not the most money).
--- start
from collections import Counter, defaultdict


def spending(payments):
    pass


def busiest(payments):
    pass


payments = [
    {"person": "ada", "amount": 90},
    {"person": "bo", "amount": 5},
    {"person": "bo", "amount": 10},
]
print(spending(payments))
print(busiest(payments))
--- answer
from collections import Counter, defaultdict


def spending(payments):
    totals = defaultdict(int)
    for payment in payments:
        totals[payment["person"]] += payment["amount"]
    return dict(totals)


def busiest(payments):
    counts = Counter(payment["person"] for payment in payments)
    return counts.most_common(1)[0][0]


payments = [
    {"person": "ada", "amount": 90},
    {"person": "bo", "amount": 5},
    {"person": "bo", "amount": 10},
]
print(spending(payments))
print(busiest(payments))
--- check The sums are right
return gives('spending(payments)', {'ada': 90, 'bo': 15}) and gives('spending([])', {})
> defaultdict(int) starts each new key at 0. dict(...) makes it a normal dictionary.
--- check The busiest person is found
return gives('busiest(payments)', 'bo')
> Count the names, and not the money.
--- hint
`totals = defaultdict(int)` and in the loop `totals[payment["person"]] += payment["amount"]`.
--- hint
`Counter(payment["person"] for payment in payments)` counts the names.
--- hint
`most_common(1)` gives a list with one tuple. Its name is `[0][0]`.
=== errors | When things go wrong
--- text
Some things fail: a text is not a number, a file is missing, a server is down. Python then raises an **exception**. Without help, the program stops.
`try` runs the risky lines. `except` catches one kind of problem.
--- code
try:
    number = int("twelve")
except ValueError:
    number = 0
print(number)
--- prints
0
--- text
Catch only the kind that you expect. A bare `except` hides real mistakes, and you search for hours.
With `raise` you report a problem yourself. This is better than a quiet wrong answer.
--- code
def half(number):
    if number < 0:
        raise ValueError("The number is negative")
    return number / 2

try:
    half(-1)
except ValueError as error:
    print(error)
--- prints
The number is negative
--- task
Write parse_age(text). It returns the age as a number. If the text is not a whole number, or not from 0 to 130, it raises a ValueError. Then write safe_age(text), which returns the age, or None when parse_age raises.
--- start
def parse_age(text):
    age = int(text)
    # Raise a ValueError if the age is impossible.
    return age


def safe_age(text):
    # Use parse_age, and catch the ValueError.
    pass


print(safe_age("36"))
print(safe_age("old"))
--- answer
def parse_age(text):
    age = int(text)
    if age < 0 or age > 130:
        raise ValueError("The age must be from 0 to 130")
    return age


def safe_age(text):
    try:
        return parse_age(text)
    except ValueError:
        return None


print(safe_age("36"))
print(safe_age("old"))
--- check A good age comes back as a number
return gives('parse_age("36")', 36) and gives('parse_age("0")', 0) and gives('parse_age("130")', 130)
> 0 and 130 are both fine.
--- check Impossible ages raise a ValueError
return raises('parse_age("-1")', ValueError) and raises('parse_age("200")', ValueError)
> int accepts -1 and 200. You must check the range yourself, and use raise.
--- check Text raises a ValueError too
return raises('parse_age("old")', ValueError)
> int already does this. Do not catch it in parse_age.
--- check safe_age never stops the program
return gives('safe_age("40")', 40) and gives('safe_age("old")', None) and gives('safe_age("999")', None)
> Call parse_age inside try, and return None in the except.
--- hint
In parse_age, add an if between the two lines that are there.
--- hint
`if age < 0 or age > 130:` and then `raise ValueError("...")`.
--- hint
In safe_age: `try:`, `return parse_age(text)`, `except ValueError:`, `return None`.
=== ownerrors | Errors with a meaning
--- text
A ValueError can mean anything. In a larger program, you want to say what exactly went wrong. So you make your own kinds of error. Each one is a class that builds on `Exception`.
--- code
class ShopError(Exception):
    pass

class OutOfStock(ShopError):
    pass

try:
    raise OutOfStock("No tea left")
except ShopError as error:
    print(type(error).__name__, error)
--- prints
OutOfStock No tea left
--- text
`OutOfStock` is also a `ShopError`. So a caller can catch one kind, or all kinds of the shop.

`finally` runs always, with an error or without one. Use it to clean up.
--- code
try:
    int("x")
except ValueError:
    print("bad number")
finally:
    print("cleaned up")
--- prints
bad number
cleaned up
--- task
Make BankError, and two kinds of it: UnknownAccount and NotEnoughMoney. Write transfer(accounts, source, target, amount) for a dictionary of names and money. An unknown name raises UnknownAccount. Too little money raises NotEnoughMoney. When it fails, no money may move.
--- start
class BankError(Exception):
    pass


# Make the two other kinds.


def transfer(accounts, source, target, amount):
    accounts[source] -= amount
    accounts[target] += amount


accounts = {"ada": 50, "bo": 10}
transfer(accounts, "ada", "bo", 20)
print(accounts)
--- answer
class BankError(Exception):
    pass


class UnknownAccount(BankError):
    pass


class NotEnoughMoney(BankError):
    pass


def transfer(accounts, source, target, amount):
    for name in (source, target):
        if name not in accounts:
            raise UnknownAccount(name)
    if accounts[source] < amount:
        raise NotEnoughMoney(f"{source} has only {accounts[source]}")
    accounts[source] -= amount
    accounts[target] += amount


accounts = {"ada": 50, "bo": 10}
transfer(accounts, "ada", "bo", 20)
print(accounts)
--- check A good transfer moves the money
a = {'x': 5, 'y': 0}
transfer(a, 'x', 'y', 5)
return a == {'x': 0, 'y': 5}
> It must be possible to move everything.
--- check The kinds belong together
return issubclass(UnknownAccount, BankError) and issubclass(NotEnoughMoney, BankError)
> Write the parent in parentheses: class UnknownAccount(BankError):
--- check An unknown name is refused, and nothing moves
a = {'x': 5}
try:
    transfer(a, 'x', 'nobody', 5)
except UnknownAccount:
    return a == {'x': 5} and raises('transfer({"x": 1}, "nobody", "x", 1)', UnknownAccount)
return False
> Check both names before you change any number.
--- check Too little money is refused
return raises('transfer({"x": 1, "y": 0}, "x", "y", 2)', NotEnoughMoney)
> Compare the money of the source with the amount.
--- hint
The two classes need only `pass` in them.
--- hint
All checks come first, and all changes come last. Then a failure cannot leave a half-done job.
--- hint
`if name not in accounts: raise UnknownAccount(name)` for both names.
=== json | Talk in JSON
--- text
Programs on different computers send text to each other. **JSON** is the usual form of that text. It looks almost like a dictionary.
`import` brings in a tool that comes with Python. `json.loads` turns text into Python values. `json.dumps` turns values into text.
--- code
import json

text = '{"name": "Ada", "admin": true}'
user = json.loads(text)
print(user["name"], user["admin"])
print(json.dumps({"ok": True, "error": None}))
--- prints
Ada True
{"ok": true, "error": null}
--- text
Do you see it? JSON writes `true` and `null`. Python writes `True` and `None`. The tool translates.
Bad text raises `json.JSONDecodeError`. Text from outside can always be bad.
--- task
Write total_price(text). It gets a JSON text such as {"items": [{"price": 5, "amount": 2}]}, and returns a JSON text such as {"total": 10}. For text that is not JSON, it returns {"error": "bad json"} as JSON.
--- start
import json


def total_price(text):
    order = json.loads(text)
    total = 0
    # Add price times amount for each item.

    return json.dumps({"total": total})


print(total_price('{"items": [{"price": 5, "amount": 2}]}'))
--- answer
import json


def total_price(text):
    try:
        order = json.loads(text)
    except json.JSONDecodeError:
        return json.dumps({"error": "bad json"})
    total = 0
    for item in order["items"]:
        total += item["price"] * item["amount"]
    return json.dumps({"total": total})


print(total_price('{"items": [{"price": 5, "amount": 2}]}'))
--- check One item
return gives('total_price(\'{"items": [{"price": 5, "amount": 2}]}\')', '{"total": 10}')
> order["items"] is a list of dictionaries. Go through it with a loop.
--- check Many items, or none
return gives('total_price(\'{"items": [{"price": 5, "amount": 2}, {"price": 3, "amount": 1}]}\')', '{"total": 13}') and gives('total_price(\'{"items": []}\')', '{"total": 0}')
> Add to total in each round. total += 5 is short for total = total + 5.
--- check Bad text gives an error as JSON
return gives('total_price("hello")', '{"error": "bad json"}')
> Put only json.loads into the try.
--- hint
Start with the loop: `for item in order["items"]:`.
--- hint
In the loop: `total += item["price"] * item["amount"]`.
--- hint
Around json.loads: `try:` and `except json.JSONDecodeError:`, and there return `json.dumps({"error": "bad json"})`.
=== dates | What time is it?
--- text
Time is a source of many bugs, because places have different clocks. The rule for backends: **store and send UTC**, the world time. Turn it into local time only for the screen.
--- code
from datetime import datetime, timedelta, timezone

start = datetime(2027, 1, 30, 22, 0, tzinfo=timezone.utc)
end = start + timedelta(hours=3)
print(end.isoformat())
print((end - start).total_seconds())
--- prints
2027-01-31T01:00:00+00:00
10800.0
--- text
`isoformat` writes the standard form for APIs. `datetime.fromisoformat` reads it back. `datetime.now(timezone.utc)` is the present time.

A function that calls `now` inside is hard to test, because its result changes. So give the time as a parameter.
--- task
Write is_expired(created, now, days). Both times are datetimes. It is True when more than that many days passed. Then write ago(created, now), which returns "just now" below one minute, "5 minutes ago" below one hour, "3 hours ago" below one day, and "2 days ago" from there. You can ignore that "1 minutes" is bad English.
--- start
from datetime import datetime, timedelta, timezone


def is_expired(created, now, days):
    pass


def ago(created, now):
    seconds = (now - created).total_seconds()


now = datetime(2027, 1, 10, 12, 0, tzinfo=timezone.utc)
print(ago(now - timedelta(minutes=5), now))
--- answer
from datetime import datetime, timedelta, timezone


def is_expired(created, now, days):
    return now - created > timedelta(days=days)


def ago(created, now):
    seconds = (now - created).total_seconds()
    if seconds < 60:
        return "just now"
    if seconds < 3600:
        return f"{int(seconds // 60)} minutes ago"
    if seconds < 86400:
        return f"{int(seconds // 3600)} hours ago"
    return f"{int(seconds // 86400)} days ago"


now = datetime(2027, 1, 10, 12, 0, tzinfo=timezone.utc)
print(ago(now - timedelta(minutes=5), now))
--- check Expiry is exact
t = datetime(2027, 1, 1, tzinfo=timezone.utc)
return is_expired(t, t + timedelta(days=7), 7) is False and is_expired(t, t + timedelta(days=7, seconds=1), 7) is True
> Two datetimes give a timedelta when you subtract them. You can compare it with another timedelta.
--- check Seconds and minutes
return gives('ago(now - timedelta(seconds=59), now)', 'just now') and gives('ago(now - timedelta(minutes=59), now)', '59 minutes ago')
> One minute has 60 seconds. int(...) takes the .0 away.
--- check Hours and days
return gives('ago(now - timedelta(hours=3, minutes=10), now)', '3 hours ago') and gives('ago(now - timedelta(days=2, hours=5), now)', '2 days ago')
> An hour has 3600 seconds, and a day has 86400.
--- hint
`return now - created > timedelta(days=days)`
--- hint
Ask for the smallest time first. Each if returns, so you need no elif.
--- hint
`f"{int(seconds // 3600)} hours ago"` is the one for hours.
=== money | Never lose a cent
--- text
Computers store decimals such as 0.1 only nearly. The mistake is tiny, but with money it adds up.
--- code
print(0.1 + 0.2)
print(0.1 + 0.2 == 0.3)
--- prints
0.30000000000000004
False
--- text
There are two good ways. One is to count **cents** as whole numbers: 4.50 becomes 450. Payment services such as Stripe do this. The other is `Decimal`, which calculates as you do on paper. Give it a text, and not a float.
--- code
from decimal import Decimal

print(Decimal("0.1") + Decimal("0.2"))
print(int(Decimal("4.50") * 100))
--- prints
0.3
450
--- text
`divmod(100, 3)` gives the whole part and the rest: 33 and 1. You need it when you share money, because somebody must get the last cent.
--- task
Write to_cents(text), which turns a text such as "19.99" into whole cents. Write split(cents, people), which returns a list of shares. The shares add up to exactly the whole amount. The first people get one cent more when there is a rest. split(100, 3) is [34, 33, 33].
--- start
from decimal import Decimal


def to_cents(text):
    return int(float(text) * 100)


def split(cents, people):
    pass


print(to_cents("19.99"))
print(split(100, 3))
--- answer
from decimal import Decimal


def to_cents(text):
    return int(Decimal(text) * 100)


def split(cents, people):
    share, rest = divmod(cents, people)
    return [share + 1 if number < rest else share for number in range(people)]


print(to_cents("19.99"))
print(split(100, 3))
--- check to_cents loses nothing
return gives('to_cents("19.99")', 1999) and gives('to_cents("0.29")', 29) and gives('to_cents("7")', 700)
> float("19.99") * 100 is a little less than 1999. Use Decimal.
--- check The shares are fair
return gives('split(100, 3)', [34, 33, 33]) and gives('split(90, 3)', [30, 30, 30]) and gives('split(5, 4)', [2, 1, 1, 1])
> divmod gives the share and the rest. The rest says how many people get one more.
--- check No cent is lost
return all(sum(split(c, p)) == c and len(split(c, p)) == p for c in (1, 99, 1001) for p in (1, 2, 7))
> Add up your shares, and compare them with the amount.
--- hint
Replace float by Decimal in to_cents.
--- hint
`share, rest = divmod(cents, people)`
--- hint
Go through `range(people)`. While the number is smaller than rest, the share is one larger.
=== regex | Find a pattern
--- text
Sometimes `split` and `find` are not enough. A **regular expression** describes the shape of a text. Write it with an `r` before the quote.
--- code
import re

print(re.findall(r"\d+", "3 cats and 12 dogs"))
--- prints
['3', '12']
--- text
`\d` is a digit, `\w` a letter, digit or underscore, `\s` a space, and `.` any sign. `+` means one or more, `*` zero or more, and `{4}` exactly four. `[a-z]` is one sign out of a group.

Parentheses catch a part. A name such as `(?P<year>...)` makes it easy to read. `fullmatch` wants that the whole text fits, and gives `None` if it does not.
--- code
import re

match = re.fullmatch(r"(?P<year>\d{4})-(?P<month>\d{2})", "2027-01")
print(match["year"], match["month"])
print(re.fullmatch(r"\d{4}", "20271"))
--- prints
2027 01
None
--- text
Keep patterns short. If nobody can read one, use normal code.
--- task
A server writes lines such as "GET /users/7 200 35ms". Write parse_line(line). It returns {"method": "GET", "path": "/users/7", "status": 200, "ms": 35}, with numbers for status and ms, or None if the line has another shape. Methods have capital letters only. Then write hide_emails(text), which replaces each email by "[email]". re.sub(pattern, new, text) replaces.
--- start
import re

LINE = re.compile(r"(?P<method>[A-Z]+) ")


def parse_line(line):
    match = LINE.fullmatch(line)
    if match is None:
        return None


def hide_emails(text):
    pass


print(parse_line("GET /users/7 200 35ms"))
print(hide_emails("Write to ada@example.com today"))
--- answer
import re

LINE = re.compile(r"(?P<method>[A-Z]+) (?P<path>/\S*) (?P<status>\d{3}) (?P<ms>\d+)ms")


def parse_line(line):
    match = LINE.fullmatch(line)
    if match is None:
        return None
    return {
        "method": match["method"],
        "path": match["path"],
        "status": int(match["status"]),
        "ms": int(match["ms"]),
    }


def hide_emails(text):
    return re.sub(r"[\w.+-]+@[\w-]+\.[\w.-]*\w", "[email]", text)


print(parse_line("GET /users/7 200 35ms"))
print(hide_emails("Write to ada@example.com today"))
--- check A good line is read
return gives('parse_line("GET /users/7 200 35ms")', {'method': 'GET', 'path': '/users/7', 'status': 200, 'ms': 35}) and gives('parse_line("POST / 201 4ms")["path"]', '/')
> \S is any sign that is not a space. Turn the two numbers into int.
--- check Other lines give None
return gives('parse_line("hello")', None) and gives('parse_line("GET /a 20 5ms")', None) and gives('parse_line("get /a 200 5ms")', None)
> The status has exactly three digits: \d{3}.
--- check Emails are hidden
return gives('hide_emails("Write to ada@example.com today")', 'Write to [email] today') and gives('hide_emails("a.b+c@mail.example.org, x@y.co")', '[email], [email]') and gives('hide_emails("No mail @ all")', 'No mail @ all')
> Before the @ come letters, digits, dots, plus and minus. After it comes a name, a dot, and more.
--- hint
Add one group after the other, with a space between: path, status, ms.
--- hint
`(?P<path>/\S*) (?P<status>\d{3}) (?P<ms>\d+)ms`
--- hint
For the emails: `re.sub(r"[\w.+-]+@[\w-]+\.[\w.-]*\w", "[email]", text)`.
=== csv | Open and close
--- text
Tables often come as **CSV**: one record in each line, with commas between the values. Do not cut the lines yourself, because a value can have a comma in it. Python has a reader.

A file must be closed after you use it. `with` does this for you, also when an error happens. `io.StringIO` is a pretend file in memory. The code is the same for a real file from `open("people.csv")`.
--- code
import csv
import io

text = "name,city\nAda,\"London, UK\"\n"
with io.StringIO(text) as file:
    for row in csv.DictReader(file):
        print(row["name"], "|", row["city"])
--- prints
Ada | London, UK
--- text
Every value from a CSV is a text, also numbers. And real tables have broken lines. A good import does not stop at the first one. It collects the errors with their line numbers.
--- task
Write import_products(file) for a CSV with name and price. Return a tuple of two lists. The first has {"name": ..., "price": ...} for each good row, with price as an int. The second has a text for each bad row, such as "line 3: bad price". The first row after the header is line 2.
--- start
import csv
import io


def import_products(file):
    products = []
    errors = []
    for line, row in enumerate(csv.DictReader(file), start=2):
        pass
    return products, errors


text = "name,price\nTea,3\nCake,free\n"
with io.StringIO(text) as file:
    print(import_products(file))
--- answer
import csv
import io


def import_products(file):
    products = []
    errors = []
    for line, row in enumerate(csv.DictReader(file), start=2):
        try:
            products.append({"name": row["name"], "price": int(row["price"])})
        except ValueError:
            errors.append(f"line {line}: bad price")
    return products, errors


text = "name,price\nTea,3\nCake,free\n"
with io.StringIO(text) as file:
    print(import_products(file))
--- check Good rows are products
return import_products(io.StringIO('name,price\nTea,3\nCake,5\n')) == ([{'name': 'Tea', 'price': 3}, {'name': 'Cake', 'price': 5}], [])
> row["price"] is a text. int turns it into a number.
--- check Bad rows are errors with their line
return import_products(io.StringIO('name,price\nTea,x\nCake,5\nPie,\n')) == ([{'name': 'Cake', 'price': 5}], ['line 2: bad price', 'line 4: bad price'])
> Put the try inside the loop. Then one bad row does not stop the others.
--- check A comma in quotes is part of the name
return import_products(io.StringIO('name,price\n"Tea, green",3\n'))[0] == [{'name': 'Tea, green', 'price': 3}]
> DictReader does this for you. Do not use split.
--- hint
int raises a ValueError for a text such as free, and also for an empty one.
--- hint
In the loop: `try:` and append the product, `except ValueError:` and append the error.
--- hint
The error is `f"line {line}: bad price"`.
=== generators | One at a time
--- text
A list keeps everything in memory. With ten million rows, that is too much. A **generator** makes one value, waits, and makes the next only when somebody asks.

You write it like a function, with `yield` in place of `return`.
--- code
def countdown(number):
    while number > 0:
        yield number
        number -= 1

for value in countdown(3):
    print(value)
--- prints
3
2
1
--- text
`next` asks for one value. The code runs until the next `yield`, and stops there. So a generator can even be endless.
--- code
def ids():
    number = 1
    while True:
        yield number
        number += 1

source = ids()
print(next(source), next(source))
--- prints
1 2
--- text
Backends use this to send data in **batches**. A thousand inserts with one row each are slow. Ten inserts with a hundred rows are fast.
--- task
Write batches(items, size), a generator that gives lists of size items. The last list can be shorter. It must work for any source, also for one without an end, so do not use len or a slice.
--- start
def batches(items, size):
    batch = []
    for item in items:
        batch.append(item)
        # Is the batch full?


print(batches([1, 2, 3, 4, 5], 2))
--- answer
def batches(items, size):
    batch = []
    for item in items:
        batch.append(item)
        if len(batch) == size:
            yield batch
            batch = []
    if batch:
        yield batch


print(list(batches([1, 2, 3, 4, 5], 2)))
--- check Full batches come out
return list(batches([1, 2, 3, 4], 2)) == [[1, 2], [3, 4]]
> When the batch has size items, yield it, and start a new list. There must be no empty batch at the end.
--- check The rest comes last
return list(batches([1, 2, 3, 4, 5], 2)) == [[1, 2], [3, 4], [5]] and list(batches([], 3)) == []
> After the loop, some items can be left over.
--- check It works with an endless source
def endless():
    n = 0
    while True:
        n += 1
        if n > 1000: raise RuntimeError("You read too far")
        yield n
g = batches(endless(), 3)
return next(g) == [1, 2, 3] and next(g) == [4, 5, 6]
> Do not turn the items into a list. Yield as soon as a batch is full.
--- hint
`if len(batch) == size:` and in it `yield batch`.
--- hint
After the yield, write `batch = []`. Do not use clear, because it would also empty the list that you gave away.
--- hint
After the loop: `if batch: yield batch`.
=== classes | Your own kind of thing
--- text
A dictionary accepts any key, so a typo such as `user["emial"]` appears only when the program runs. A **class** describes one kind of thing, with fixed fields.
`@dataclass` writes the boring parts for you. After each field you write its type. These **type hints** help your editor to find mistakes. Python itself does not check them.
--- code
from dataclasses import dataclass

@dataclass
class Book:
    title: str
    pages: int = 100

    def is_long(self) -> bool:
        return self.pages > 300

book = Book("Dune", pages=612)
print(book.title, book.is_long())
print(Book("Notes"))
--- prints
Dune True
Book(title='Notes', pages=100)
--- text
A function in a class is a **method**. `self` is the thing itself: `book.is_long()` looks at the pages of that book. Popular Python web tools, such as FastAPI with Pydantic, build on this style.
--- task
Write a dataclass Account with owner (a str) and balance (an int, 0 at the start). deposit(amount) adds money. withdraw(amount) takes money away, and raises a ValueError if there is not enough.
--- start
from dataclasses import dataclass


@dataclass
class Account:
    owner: str
    # Add balance, deposit and withdraw.


account = Account("Ada")
print(account)
--- answer
from dataclasses import dataclass


@dataclass
class Account:
    owner: str
    balance: int = 0

    def deposit(self, amount: int) -> None:
        self.balance += amount

    def withdraw(self, amount: int) -> None:
        if amount > self.balance:
            raise ValueError("Not enough money")
        self.balance -= amount


account = Account("Ada")
account.deposit(50)
print(account)
--- check A new account has 0
return gives('Account("Bo").balance', 0)
> A field can have a first value: pages: int = 100.
--- check deposit adds money
a = Account('Bo')
a.deposit(30)
a.deposit(5)
return a.balance == 35
> Change self.balance, and not only balance.
--- check withdraw takes money away
a = Account('Bo', 50)
a.withdraw(50)
return a.balance == 0
> It must be possible to take everything.
--- check Too much raises a ValueError, and the money stays
a = Account('Bo', 10)
try:
    a.withdraw(11)
except ValueError:
    return a.balance == 10
return False
> Check first, and change the balance after that.
--- hint
The field is `balance: int = 0`. The methods go below it, with the same indent.
--- hint
`def deposit(self, amount: int) -> None:` and in it `self.balance += amount`.
--- hint
In withdraw, first `if amount > self.balance: raise ValueError("Not enough money")`, then take it away.
=== composition | Parts that you can swap
--- text
An object can hold other objects. The large one does not need to know how the small one works. It only needs to know which methods it has.
--- code
class Lamp:
    def turn_on(self):
        return "light"

class Radio:
    def turn_on(self):
        return "music"

class Switch:
    def __init__(self, device):
        self.device = device

    def press(self):
        return self.device.turn_on()

print(Switch(Lamp()).press())
print(Switch(Radio()).press())
--- prints
light
music
--- text
`__init__` runs when you make an object. Here it keeps the device that you gave.

This is one of the most important ideas in backend code. It is called **dependency injection**: a class gets its tools from outside. In production you give it a real email service. In a test you give it a fake that only remembers.
--- task
Write Signup. It gets a mailer and a dictionary users. register(email) raises a ValueError if the email is already there. If not, it stores {"email": email} under the email, and calls mailer.send(email, "Welcome!"). Then finish FakeMailer: send must add the tuple (to, text) to the list sent.
--- start
class FakeMailer:
    def __init__(self):
        self.sent = []

    def send(self, to, text):
        pass


class Signup:
    def __init__(self, mailer, users):
        pass

    def register(self, email):
        pass


mailer = FakeMailer()
signup = Signup(mailer, {})
signup.register("ada@example.com")
print(mailer.sent)
--- answer
class FakeMailer:
    def __init__(self):
        self.sent = []

    def send(self, to, text):
        self.sent.append((to, text))


class Signup:
    def __init__(self, mailer, users):
        self.mailer = mailer
        self.users = users

    def register(self, email):
        if email in self.users:
            raise ValueError("This email is already registered")
        self.users[email] = {"email": email}
        self.mailer.send(email, "Welcome!")


mailer = FakeMailer()
signup = Signup(mailer, {})
signup.register("ada@example.com")
print(mailer.sent)
--- check The fake remembers
m = FakeMailer()
m.send('a', 'b')
return m.sent == [('a', 'b')]
> Append one tuple. That needs two pairs of parentheses.
--- check A new user is stored and gets a mail
m, u = FakeMailer(), {}
Signup(m, u).register('x@y.co')
return u == {'x@y.co': {'email': 'x@y.co'}} and m.sent == [('x@y.co', 'Welcome!')]
> Keep both things in __init__ with self, and use them in register.
--- check The same email twice is refused, without a second mail
m = FakeMailer()
s = Signup(m, {})
s.register('x@y.co')
try:
    s.register('x@y.co')
except ValueError:
    return len(m.sent) == 1
return False
> Check first. Then store, then send.
--- check Any mailer works
class Other:
    def send(self, to, text): self.last = to
o = Other()
Signup(o, {}).register('q@q.co')
return o.last == 'q@q.co'
> Use self.mailer, and do not make a FakeMailer inside of Signup.
--- hint
`self.mailer = mailer` and `self.users = users` keep the parts.
--- hint
In register, start with `if email in self.users: raise ValueError(...)`.
--- hint
The fake needs `self.sent.append((to, text))`.
=== enums | Only these values
--- text
An order can be new, paid, shipped or cancelled. As texts, a typo such as "payed" goes unseen. An **Enum** has a fixed list of values.
--- code
from enum import Enum

class Status(Enum):
    NEW = "new"
    PAID = "paid"

print(Status.PAID.value)
print(Status("new") == Status.NEW)
--- prints
paid
True
--- text
`Status("payed")` raises a ValueError at once. That is what you want.

Many things in a backend are a **state machine**: only some steps are allowed. A new order can be paid, but a shipped one cannot. Write the allowed steps as data, and not as many ifs.
--- task
Finish Status with NEW, PAID, SHIPPED and CANCELLED, with the values in small letters. NEW can go to PAID or CANCELLED. PAID can go to SHIPPED or CANCELLED. The other two are the end. Write advance(current, target), which returns the target, or raises a ValueError if the step is not allowed.
--- start
from enum import Enum


class Status(Enum):
    NEW = "new"


ALLOWED = {
    # Which steps are allowed from each status?
}


def advance(current, target):
    return target


print(advance(Status.NEW, Status.NEW))
--- answer
from enum import Enum


class Status(Enum):
    NEW = "new"
    PAID = "paid"
    SHIPPED = "shipped"
    CANCELLED = "cancelled"


ALLOWED = {
    Status.NEW: {Status.PAID, Status.CANCELLED},
    Status.PAID: {Status.SHIPPED, Status.CANCELLED},
    Status.SHIPPED: set(),
    Status.CANCELLED: set(),
}


def advance(current, target):
    if target not in ALLOWED[current]:
        raise ValueError(f"{current.value} cannot become {target.value}")
    return target


print(advance(Status.NEW, Status.PAID))
--- check All four are there
return [s.value for s in Status] == ['new', 'paid', 'shipped', 'cancelled']
> Keep the order of the task.
--- check Good steps work
return advance(Status.NEW, Status.PAID) is Status.PAID and advance(Status.PAID, Status.SHIPPED) is Status.SHIPPED and advance(Status.PAID, Status.CANCELLED) is Status.CANCELLED
> ALLOWED gives a set of targets for each status.
--- check Bad steps raise a ValueError
return raises('advance(Status.NEW, Status.SHIPPED)', ValueError) and raises('advance(Status.SHIPPED, Status.CANCELLED)', ValueError) and raises('advance(Status.CANCELLED, Status.NEW)', ValueError)
> A status at the end has an empty set: set().
--- hint
An entry looks like this: `Status.NEW: {Status.PAID, Status.CANCELLED},`.
--- hint
Give all four an entry. If not, you get a KeyError.
--- hint
`if target not in ALLOWED[current]: raise ValueError(...)`
=== testing | Prove that it works
--- text
A **test** is code that checks other code. You run all tests after each change. Then you know in seconds if something broke.

`assert` stops the program when its condition is false. A test is a function that begins with `test_`. The tool **pytest** finds and runs these functions. Here you call them yourself.
--- code
def add(a, b):
    return a + b

def test_add():
    assert add(2, 3) == 5
    assert add(-1, 1) == 0

test_add()
print("all good")
--- prints
all good
--- text
Test the normal case, and then the edges: nothing, one, the exact border, and wrong input. Most bugs live there.
--- code
def fails(function, value):
    try:
        function(value)
    except ValueError:
        return True
    return False

print(fails(int, "x"), fails(int, "4"))
--- prints
True False
--- text
A test that never fails is worth nothing. In this challenge, your test must catch versions with a bug.
--- task
shipping(weight) must give 5 up to 1 kilo with 1 included, 9 up to 10 kilos with 10 included, and 20 above. A weight of 0 or less raises a ValueError. The function is correct. Write test_shipping(shipping), which gets a function and uses assert to test it. The app runs your test with four broken versions, and it must fail for each.
--- start
def shipping(weight):
    if weight <= 0:
        raise ValueError("The weight must be positive")
    if weight <= 1:
        return 5
    if weight <= 10:
        return 9
    return 20


def test_shipping(shipping):
    assert shipping(0.5) == 5


test_shipping(shipping)
print("all good")
--- answer
def shipping(weight):
    if weight <= 0:
        raise ValueError("The weight must be positive")
    if weight <= 1:
        return 5
    if weight <= 10:
        return 9
    return 20


def raises_error(function, value):
    try:
        function(value)
    except ValueError:
        return True
    return False


def test_shipping(shipping):
    assert shipping(0.5) == 5
    assert shipping(1) == 5
    assert shipping(5) == 9
    assert shipping(10) == 9
    assert shipping(11) == 20
    assert raises_error(shipping, 0)
    assert raises_error(shipping, -1)


test_shipping(shipping)
print("all good")
--- check The correct version passes
test_shipping(lambda w: (_ for _ in ()).throw(ValueError()) if w <= 0 else 5 if w <= 1 else 9 if w <= 10 else 20)
return True
> One of your asserts is wrong. Compare it with the rules.
--- check It catches a wrong border at 1
try:
    test_shipping(lambda w: (_ for _ in ()).throw(ValueError()) if w <= 0 else 5 if w < 1 else 9 if w <= 10 else 20)
except AssertionError:
    return True
return False
> Test a weight of exactly 1.
--- check It catches a wrong border at 10
try:
    test_shipping(lambda w: (_ for _ in ()).throw(ValueError()) if w <= 0 else 5 if w <= 1 else 9 if w < 10 else 20)
except AssertionError:
    return True
return False
> Test a weight of exactly 10.
--- check It catches a wrong price for heavy things
try:
    test_shipping(lambda w: (_ for _ in ()).throw(ValueError()) if w <= 0 else 5 if w <= 1 else 9)
except AssertionError:
    return True
return False
> Test a weight above 10.
--- check It catches a missing error at 0
try:
    test_shipping(lambda w: (_ for _ in ()).throw(ValueError()) if w < 0 else 5 if w <= 1 else 9 if w <= 10 else 20)
except AssertionError:
    return True
return False
> A weight of 0 must raise. Write a small helper as in the lesson, and assert that it gives True.
--- hint
Write one assert for each rule, and one for each border.
--- hint
Borders are 1 and 10. Above the last border, try 11.
--- hint
Copy the helper `fails` from the lesson. Then write `assert fails(shipping, 0)`.
=== report | From log to report
--- text
The end of chapter two. This is a job that backend engineers do often: read messy text, clean it, group it, and answer questions about it.

A server log has one line for each request. Somebody asks: "Which page is slow, and which one has errors?" You can answer in 30 lines.
--- code
times = [30, 10, 20]
print(sum(times) / len(times))
print(max(times))
--- prints
20.0
30
--- text
Make a plan first. Read each line into a record. Skip the bad ones. Group the records by path. Calculate the numbers for each group. Sort the result.
--- task
Write analyze(log). Each good line looks like "GET /users 200 35", with method, path, status and milliseconds. Skip all other lines. Return a list with one dictionary for each path: {"path": ..., "count": ..., "average": ..., "errors": ...}. average is rounded to one decimal. errors counts the statuses from 500 upward. The slowest average comes first, and with the same average, sort by path.
--- start
def analyze(log):
    pass


LOG = """GET /users 200 30
GET /users 500 90
broken line
POST /orders 201 100
GET /health 200 1"""

for row in analyze(LOG) or []:
    print(row)
--- answer
from collections import defaultdict


def parse(line):
    parts = line.split()
    if len(parts) != 4:
        return None
    try:
        return {"path": parts[1], "status": int(parts[2]), "ms": int(parts[3])}
    except ValueError:
        return None


def analyze(log):
    groups = defaultdict(list)
    for line in log.splitlines():
        record = parse(line)
        if record:
            groups[record["path"]].append(record)
    rows = []
    for path, records in groups.items():
        rows.append({
            "path": path,
            "count": len(records),
            "average": round(sum(record["ms"] for record in records) / len(records), 1),
            "errors": len([record for record in records if record["status"] >= 500]),
        })
    return sorted(rows, key=lambda row: (-row["average"], row["path"]))


LOG = """GET /users 200 30
GET /users 500 90
broken line
POST /orders 201 100
GET /health 200 1"""

for row in analyze(LOG) or []:
    print(row)
--- check One path is correct
return gives('analyze("GET /a 200 10\\nGET /a 503 25")', [{'path': '/a', 'count': 2, 'average': 17.5, 'errors': 1}])
> splitlines cuts the log into lines, and split cuts a line at its spaces.
--- check Bad lines are skipped
return gives('analyze("hello\\nGET /a 200\\nGET /a ok 10\\n\\nGET /b 200 3")', [{'path': '/b', 'count': 1, 'average': 3.0, 'errors': 0}]) and gives('analyze("")', [])
> A line needs exactly four parts, and two of them must be numbers.
--- check The slowest comes first
return [r['path'] for r in analyze(LOG)] == ['/orders', '/users', '/health']
> Sort by the average with a minus.
--- check The same average sorts by path
return [r['path'] for r in analyze('GET /b 200 5\nGET /a 200 5')] == ['/a', '/b']
> The key can return a tuple.
--- hint
Write a function parse(line) first. It returns a record or None. Test it alone.
--- hint
Group with `defaultdict(list)`, and then go through `groups.items()`.
--- hint
The last line is `return sorted(rows, key=lambda row: (-row["average"], row["path"]))`.
"""#)
}
