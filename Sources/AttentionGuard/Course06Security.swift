extension Course {
    static let security = chapter("Security", #"""
=== passwords | Never store a password
--- text
Databases get stolen. So you never store a password, but only a **hash** of it. You cannot calculate back from a hash. At the login, you hash what the person typed, and compare.

A normal hash such as SHA-256 is too fast. A thief can try billions each second. A password hash is slow on purpose. And a **salt**, some random bytes for each user, makes sure that two people with the same password get different hashes.
--- code
import hashlib

one = hashlib.pbkdf2_hmac("sha256", b"tea", b"salt-1", 1000)
two = hashlib.pbkdf2_hmac("sha256", b"tea", b"salt-2", 1000)
print(one.hex()[:8] != two.hex()[:8])
--- prints
True
--- text
1000 is the number of rounds. Real systems use several hundred thousand. Here we take fewer, so that the checks are quick.

`secrets.token_bytes(16)` gives a good salt. `hmac.compare_digest(a, b)` compares without telling the thief, by its speed, how much was right. In a real project, use a library such as argon2 for all this.
--- task
Write hash_password(password), which returns a text "rounds$salt$hash", with salt and hash as hex, 20000 rounds, and a new salt of 16 bytes each time. Write verify(password, stored), which returns True or False. It must read the rounds from the stored text, so that you can raise them later. A broken stored text gives False.
--- start
import hashlib
import hmac
import secrets

ROUNDS = 20000


def hash_password(password):
    return password


def verify(password, stored):
    return password == stored


stored = hash_password("green tea")
print(verify("green tea", stored), verify("coffee", stored))
--- answer
import hashlib
import hmac
import secrets

ROUNDS = 20000


def hash_password(password):
    salt = secrets.token_bytes(16)
    digest = hashlib.pbkdf2_hmac("sha256", password.encode(), salt, ROUNDS)
    return f"{ROUNDS}${salt.hex()}${digest.hex()}"


def verify(password, stored):
    try:
        rounds, salt, wanted = stored.split("$")
        digest = hashlib.pbkdf2_hmac("sha256", password.encode(), bytes.fromhex(salt), int(rounds))
    except ValueError:
        return False
    return hmac.compare_digest(digest.hex(), wanted)


stored = hash_password("green tea")
print(verify("green tea", stored), verify("coffee", stored))
--- check The stored text hides the password
s = hash_password('green tea')
p = s.split('$')
return 'green' not in s and len(p) == 3 and p[0] == '20000' and len(p[1]) == 32 and len(p[2]) == 64
> Join three parts with a $ sign. .hex() turns bytes into text.
--- check The same password gives different texts
return hash_password('a') != hash_password('a')
> Make a new salt in each call.
--- check verify knows right from wrong
s = hash_password('geheim ü')
return verify('geheim ü', s) is True and verify('geheim', s) is False
> Use the salt from the stored text. bytes.fromhex turns it back into bytes.
--- check It reads the rounds from the text
h = hashlib.pbkdf2_hmac('sha256', b'x', b'12345678', 7).hex()
return verify('x', '7$' + b'12345678'.hex() + '$' + h) is True
> Do not use ROUNDS in verify.
--- check A broken text gives False
return verify('x', 'x') is False and verify('x', '') is False and verify('x', 'a$b$c') is False
> split, int and fromhex all raise a ValueError for bad input.
--- hint
`salt = secrets.token_bytes(16)`, and then `hashlib.pbkdf2_hmac("sha256", password.encode(), salt, ROUNDS)`.
--- hint
In verify: `rounds, salt, wanted = stored.split("$")`, and calculate the same hash again.
--- hint
At the end: `return hmac.compare_digest(digest.hex(), wanted)`. Put the part before it into a try.
=== sessions | Remember who it is
--- text
HTTP forgets you after each request. After a login, the server makes a long random text, the **token**, and remembers whom it belongs to. The browser sends it back each time. This is a **session**.
--- code
import secrets

token = secrets.token_urlsafe(32)
print(len(token) > 40)
--- prints
True
--- text
Use `secrets`, and never `random`. The numbers from `random` can be guessed.

A token is as good as a password. So store only its hash. A fast hash is fine here, because a random token of this length cannot be guessed. And every session needs an end.
--- task
Write a class Sessions. It gets clock, a function that returns the time in seconds. start(user_id) returns a new token that is valid for 3600 seconds. user(token) returns the user id, or None for a token that is unknown or too old. end(token) logs out. In self.items, store only the SHA-256 of a token, never the token itself.
--- start
import hashlib
import secrets
import time

LIFETIME = 3600


class Sessions:
    def __init__(self, clock=time.time):
        self.clock = clock
        self.items = {}

    def start(self, user_id):
        pass

    def user(self, token):
        pass

    def end(self, token):
        pass


sessions = Sessions()
token = sessions.start(7)
print(sessions.user(token))
--- answer
import hashlib
import secrets
import time

LIFETIME = 3600


def digest(token):
    return hashlib.sha256(token.encode()).hexdigest()


class Sessions:
    def __init__(self, clock=time.time):
        self.clock = clock
        self.items = {}

    def start(self, user_id):
        token = secrets.token_urlsafe(32)
        self.items[digest(token)] = (user_id, self.clock() + LIFETIME)
        return token

    def user(self, token):
        user_id, end = self.items.get(digest(token), (None, 0))
        if self.clock() >= end:
            self.items.pop(digest(token), None)
            return None
        return user_id

    def end(self, token):
        self.items.pop(digest(token), None)


sessions = Sessions()
token = sessions.start(7)
print(sessions.user(token))
--- check A token leads to its user
s = Sessions(lambda: 0)
a, b = s.start(1), s.start(2)
return a != b and len(a) >= 32 and s.user(a) == 1 and s.user(b) == 2
> secrets.token_urlsafe(32) makes the token.
--- check Unknown tokens give None
return Sessions(lambda: 0).user('guess') is None
> Use get, so that a missing token raises nothing.
--- check A token gets too old
now = [0]
s = Sessions(lambda: now[0])
t = s.start(1)
now[0] = 3599
ok = s.user(t) == 1
now[0] = 3600
return ok and s.user(t) is None
> Store the end time, and compare it with self.clock().
--- check Logout works, also twice
s = Sessions(lambda: 0)
t = s.start(1)
s.end(t)
s.end(t)
return s.user(t) is None
> pop(key, None) removes an entry, and raises nothing if it is not there.
--- check The token itself is not stored
s = Sessions(lambda: 0)
t = s.start(1)
return t not in repr(s.items) and hashlib.sha256(t.encode()).hexdigest() in s.items
> Use the hash of the token as the key.
--- hint
Write a small function digest(token), and use it in all three methods.
--- hint
Store a tuple: `(user_id, self.clock() + LIFETIME)`.
--- hint
`self.items.get(digest(token), (None, 0))` gives a session that is already over, if there is none.
=== signing | A token that proves itself
--- text
There is a second way, without a list on the server. The token holds the data itself, together with a **signature**. Only somebody with the secret key can make the signature. This is the idea of a **JWT**.
--- code
import hashlib
import hmac

print(hmac.new(b"secret", b"user=7", hashlib.sha256).hexdigest()[:10])
print(hmac.new(b"secret", b"user=8", hashlib.sha256).hexdigest()[:10])
--- prints
f1e5fc7418
8b34f6418e
--- text
Everybody can read the data in such a token. It is not secret, it is only protected from changes. So put no secrets into it.

The bad side: you cannot take it back before it ends. So give it a short life, for example 15 minutes. `base64` turns bytes into letters that are safe in an address.
--- code
import base64

text = base64.urlsafe_b64encode(b'{"id": 7}').decode()
print(text)
print(base64.urlsafe_b64decode(text))
--- prints
eyJpZCI6IDd9
b'{"id": 7}'
--- task
Write sign(data, key), which returns "BODY.SIGNATURE". BODY is the base64 of the JSON of data, and SIGNATURE is the HMAC-SHA256 of the BODY text as hex. Write read(token, key, now), which returns the data, or None if the signature is wrong, the form is broken, or data["exp"] is not after now. Check the signature before you read the data.
--- start
import base64
import hashlib
import hmac
import json


def signature(body, key):
    return hmac.new(key.encode(), body.encode(), hashlib.sha256).hexdigest()


def sign(data, key):
    pass


def read(token, key, now):
    pass


token = sign({"id": 7, "exp": 100}, "secret")
print(token)
--- answer
import base64
import hashlib
import hmac
import json


def signature(body, key):
    return hmac.new(key.encode(), body.encode(), hashlib.sha256).hexdigest()


def sign(data, key):
    body = base64.urlsafe_b64encode(json.dumps(data).encode()).decode()
    return f"{body}.{signature(body, key)}"


def read(token, key, now):
    body, dot, given = token.partition(".")
    if not hmac.compare_digest(given.encode(), signature(body, key).encode()):
        return None
    data = json.loads(base64.urlsafe_b64decode(body))
    if data["exp"] <= now:
        return None
    return data


token = sign({"id": 7, "exp": 100}, "secret")
print(token)
--- check The data comes back
t = sign({'id': 7, 'exp': 100}, 'k')
return t.count('.') == 1 and read(t, 'k', 50) == {'id': 7, 'exp': 100}
> body is base64.urlsafe_b64encode(json.dumps(data).encode()).decode().
--- check Changed data is refused
t = sign({'id': 7, 'exp': 100}, 'k')
fake = base64.urlsafe_b64encode(b'{"id": 1, "exp": 100}').decode() + '.' + t.split('.')[1]
return read(fake, 'k', 50) is None
> Calculate the signature of the body again, and compare it with the one in the token.
--- check Another key is refused
return read(sign({'exp': 100}, 'k'), 'other', 50) is None
> The key is a part of the signature.
--- check An old token is refused
return read(sign({'exp': 100}, 'k'), 'k', 100) is None
> At exactly exp, the token is over.
--- check Broken tokens give None
return read('', 'k', 0) is None and read('abc', 'k', 0) is None and read('a.b.c', 'k', 0) is None
> token.partition(".") always gives three parts, and never raises.
--- hint
`return f"{body}.{signature(body, key)}"`
--- hint
In read: `body, dot, given = token.partition(".")`, and compare with hmac.compare_digest.
--- hint
Only after that: `data = json.loads(base64.urlsafe_b64decode(body))`, and look at exp.
=== permissions | May they do this?
--- text
There are two questions. **Authentication**: who are you? **Authorization**: may you do this? Beginners often forget the second one.

The most common hole in web apps: `GET /invoices/124` shows an invoice of somebody else, because nobody checked the owner. You only change a number in the address.
--- code
invoice = {"id": 124, "owner": 7}
user = {"id": 8, "role": "member"}
print(user["role"] == "admin" or invoice["owner"] == user["id"])
--- prints
False
--- text
Write the rules in one place, as data. And if no rule fits, the answer is no. This is called **deny by default**.

For a thing that the person may not see, answer 404 and not 403. A 403 would tell them that it exists.
--- task
Write can(user, action, document). An admin can do everything. A user can read, edit and delete their own documents (owner is their id). An editor can also read and edit all others. A member can also read documents with public True. Everything else is False, also unknown roles and actions. Then write load(user, documents, id), which returns the document if the user can read it, and raises a KeyError if they cannot or if it is not there.
--- start
def can(user, action, document):
    return True


def load(user, documents, id):
    return documents[id]


ada = {"id": 1, "role": "member"}
print(can(ada, "read", {"owner": 2, "public": False}))
--- answer
ACTIONS = {"read", "edit", "delete"}


def can(user, action, document):
    if action not in ACTIONS:
        return False
    if user["role"] == "admin" or document["owner"] == user["id"]:
        return True
    if user["role"] == "editor":
        return action in ("read", "edit")
    if user["role"] == "member":
        return action == "read" and document["public"]
    return False


def load(user, documents, id):
    document = documents.get(id)
    if document is None or not can(user, "read", document):
        raise KeyError(id)
    return document


ada = {"id": 1, "role": "member"}
print(can(ada, "read", {"owner": 2, "public": False}))
--- check Owners and admins can do it
mine = {'owner': 1, 'public': False}
return all(can({'id': 1, 'role': r}, a, mine) is True for r in ('member', 'editor') for a in ('read', 'edit', 'delete')) and can({'id': 9, 'role': 'admin'}, 'delete', mine) is True
> The role admin or the right owner is enough for each action.
--- check An editor cannot delete
other = {'owner': 2, 'public': False}
e = {'id': 1, 'role': 'editor'}
return can(e, 'read', other) is True and can(e, 'edit', other) is True and can(e, 'delete', other) is False
> action in ("read", "edit") gives the answer.
--- check A member reads only public things
m = {'id': 1, 'role': 'member'}
return can(m, 'read', {'owner': 2, 'public': True}) is True and can(m, 'read', {'owner': 2, 'public': False}) is False and can(m, 'edit', {'owner': 2, 'public': True}) is False
> Two things must be true: the action is read, and the document is public.
--- check Unknown means no
return can({'id': 1, 'role': 'guest'}, 'read', {'owner': 2, 'public': True}) is False and can({'id': 1, 'role': 'admin'}, 'explode', {'owner': 1, 'public': True}) is False
> The last line of the function is return False. Check the action first.
--- check load does not tell what exists
docs = {5: {'owner': 2, 'public': False}, 6: {'owner': 1, 'public': False}}
u = {'id': 1, 'role': 'member'}
def error(i):
    try: load(u, docs, i)
    except KeyError as e: return str(e).replace(str(i), '')
    return None
return load(u, docs, 6) == docs[6] and error(5) == '' == error(7)
> Raise the same KeyError(id) in both cases.
--- hint
Go from strong to weak: unknown action, admin or owner, editor, member, and at the end no.
--- hint
For a member: `return action == "read" and document["public"]`.
--- hint
In load: `if document is None or not can(user, "read", document): raise KeyError(id)`.
=== ratelimit | Not so fast
--- text
One caller can send a thousand requests each second, by mistake or on purpose. A **rate limit** protects the others. It also stops people who try passwords. The answer is status 429.

A nice way is the **token bucket**. Each caller has a bucket with, for example, 5 tokens. Each request takes one. The bucket fills up slowly, one token each second, but never above 5. So short bursts are fine, and a constant storm is not.
--- code
tokens, size, rate = 1.0, 5, 0.5
seconds = 4
print(min(size, tokens + seconds * rate))
--- prints
3.0
--- text
You need no timer that fills the buckets. Calculate at the next request how much came in since the last one.
--- task
Write a class RateLimiter(size, rate, clock). size is the number of tokens in a full bucket, rate the tokens for each second, and clock() the time. A new caller starts with a full bucket. allow(caller) returns True and takes one token, or returns False if there is less than one. Then write retry_after(caller), the seconds until the next request is allowed, and 0 if it is allowed now.
--- start
class RateLimiter:
    def __init__(self, size, rate, clock):
        self.size = size
        self.rate = rate
        self.clock = clock
        self.buckets = {}  # caller: (tokens, time of the last look)

    def allow(self, caller):
        return True

    def retry_after(self, caller):
        return 0


limiter = RateLimiter(2, 1, lambda: 0)
print([limiter.allow("ada") for _ in range(3)])
--- answer
class RateLimiter:
    def __init__(self, size, rate, clock):
        self.size = size
        self.rate = rate
        self.clock = clock
        self.buckets = {}  # caller: (tokens, time of the last look)

    def tokens(self, caller):
        now = self.clock()
        tokens, last = self.buckets.get(caller, (self.size, now))
        tokens = min(self.size, tokens + (now - last) * self.rate)
        self.buckets[caller] = (tokens, now)
        return tokens

    def allow(self, caller):
        tokens = self.tokens(caller)
        if tokens < 1:
            return False
        self.buckets[caller] = (tokens - 1, self.buckets[caller][1])
        return True

    def retry_after(self, caller):
        return max(0, (1 - self.tokens(caller)) / self.rate)


limiter = RateLimiter(2, 1, lambda: 0)
print([limiter.allow("ada") for _ in range(3)])
--- check A burst is allowed, and then it stops
l = RateLimiter(3, 1, lambda: 0)
return [l.allow('a') for _ in range(5)] == [True, True, True, False, False]
> Start with size tokens, and take one for each request.
--- check Each caller has their own bucket
l = RateLimiter(1, 1, lambda: 0)
return l.allow('a') and l.allow('b') and not l.allow('a')
> Use the caller as the key in self.buckets.
--- check The bucket fills with the time
now = [0]
l = RateLimiter(2, 0.5, lambda: now[0])
l.allow('a'), l.allow('a')
now[0] = 1
half = l.allow('a')
now[0] = 2
return half is False and l.allow('a') is True and l.allow('a') is False
> Add (now - last) * rate. A look that is refused must not lose the half token.
--- check It never holds more than size
now = [0]
l = RateLimiter(2, 1, lambda: now[0])
l.allow('a')
now[0] = 1000
return [l.allow('a') for _ in range(3)] == [True, True, False]
> min(self.size, ...) stops it at the top.
--- check retry_after tells the wait
now = [0]
l = RateLimiter(1, 0.5, lambda: now[0])
first = l.retry_after('a')
l.allow('a')
return first == 0 and l.retry_after('a') == 2
> What is missing up to 1, divided by the rate, gives the seconds.
--- hint
Write a method tokens(caller) first. It calculates how many tokens there are now, and stores them with the time.
--- hint
`tokens, last = self.buckets.get(caller, (self.size, now))`, and then `min(self.size, tokens + (now - last) * self.rate)`.
--- hint
retry_after is `max(0, (1 - self.tokens(caller)) / self.rate)`.
=== webhooks | Is it really them?
--- text
A payment service tells you: "order 7 is paid". It sends a POST to your server. This is a **webhook**. But anybody can send a POST. How do you know who it was?

You and the service share a secret. The service signs the time and the body with it. You calculate the same signature, and compare. Then nobody can change the message.

One gap is left: a thief could record a real message, and send it again later. This is a **replay**. So the time is a part of the signature, and you refuse old messages. And since services send a message twice when they are not sure, you remember the ids.
--- code
header = "t=1700000000,v1=abc"
parts = dict(piece.split("=", 1) for piece in header.split(","))
print(parts)
--- prints
{'t': '1700000000', 'v1': 'abc'}
--- task
Write verify(body, header, secret, now). The header looks like the one above. The signature v1 is the HMAC-SHA256 of "TIME.BODY" as hex. Return True only if it is right, and the time is at most 300 seconds away from now. A broken header gives False. Then write handle(event, seen, paid): add event["order"] to the list paid, but only once for each event["id"]. seen is a set.
--- start
import hashlib
import hmac


def verify(body, header, secret, now):
    return True


def handle(event, seen, paid):
    paid.append(event["order"])


print(verify("{}", "t=1,v1=abc", "secret", 1))
--- answer
import hashlib
import hmac


def verify(body, header, secret, now):
    try:
        parts = dict(piece.split("=", 1) for piece in header.split(","))
        sent = int(parts["t"])
        given = parts["v1"]
    except (ValueError, KeyError):
        return False
    wanted = hmac.new(secret.encode(), f"{sent}.{body}".encode(), hashlib.sha256).hexdigest()
    return hmac.compare_digest(given.encode(), wanted.encode()) and abs(now - sent) <= 300


def handle(event, seen, paid):
    if event["id"] in seen:
        return
    seen.add(event["id"])
    paid.append(event["order"])


print(verify("{}", "t=1,v1=abc", "secret", 1))
--- check A real message is accepted
s = hmac.new(b'k', b'1000.{"a": 1}', hashlib.sha256).hexdigest()
return verify('{"a": 1}', f't=1000,v1={s}', 'k', 1300) is True
> Sign the text f"{time}.{body}" with the secret.
--- check A changed message is refused
s = hmac.new(b'k', b'1000.{"a": 1}', hashlib.sha256).hexdigest()
return verify('{"a": 2}', f't=1000,v1={s}', 'k', 1000) is False and verify('{"a": 1}', f't=1001,v1={s}', 'k', 1000) is False and verify('{"a": 1}', f't=1000,v1={s}', 'x', 1000) is False
> The body, the time and the secret all change the signature.
--- check An old message is refused
s = hmac.new(b'k', b'1000.x', hashlib.sha256).hexdigest()
return verify('x', f't=1000,v1={s}', 'k', 1301) is False
> abs(now - time) must be at most 300.
--- check A broken header gives False
return all(verify('x', h, 'k', 0) is False for h in ['', 'hello', 't=abc,v1=1', 't=5'])
> Catch both the ValueError and the KeyError: except (ValueError, KeyError):
--- check The same event counts once
seen, paid = set(), []
for e in [{'id': 'e1', 'order': 7}, {'id': 'e1', 'order': 7}, {'id': 'e2', 'order': 8}]: handle(e, seen, paid)
return paid == [7, 8]
> Look into seen first, and then add the id.
--- hint
Take the header apart as in the lesson, inside of a try.
--- hint
`hmac.new(secret.encode(), f"{sent}.{body}".encode(), hashlib.sha256).hexdigest()`
--- hint
In handle: `if event["id"] in seen: return`.
=== injection | Input is not code
--- text
You know SQL injection. The same mistake lives in other places: text from a stranger becomes a part of a language.

In HTML, a name such as `<script>...</script>` runs in the browser of everybody who sees it. This is **XSS**. `html.escape` makes it harmless.
--- code
import html

print(html.escape("<b>Tea & cake</b>"))
--- prints
&lt;b&gt;Tea &amp; cake&lt;/b&gt;
--- text
In a file path, `../../etc/passwd` climbs out of your folder. This is **path traversal**. Calculate the final path first, and then check that it is still inside. `posixpath.normpath` solves the dots.
--- code
import posixpath

print(posixpath.normpath("/files/ada/../../etc/passwd"))
--- prints
/etc/passwd
--- text
And a server that opens an address from a user can be sent to your own internal services. This is **SSRF**. Allow only hosts from a list.
--- task
Write comment_html(name, text), which returns "<p><b>NAME</b>: TEXT</p>" with both values escaped. Write safe_path(root, name), which returns the full path, or raises a ValueError if it is outside of root. Write allowed_url(url, hosts), which is True only for https and a host that is in the list.
--- start
import html
import posixpath
from urllib.parse import urlsplit


def comment_html(name, text):
    return f"<p><b>{name}</b>: {text}</p>"


def safe_path(root, name):
    return root + "/" + name


def allowed_url(url, hosts):
    return True


print(comment_html("Ada", "I <3 tea"))
print(safe_path("/files", "a/../b.txt"))
--- answer
import html
import posixpath
from urllib.parse import urlsplit


def comment_html(name, text):
    return f"<p><b>{html.escape(name)}</b>: {html.escape(text)}</p>"


def safe_path(root, name):
    path = posixpath.normpath(posixpath.join(root, name))
    if not path.startswith(root.rstrip("/") + "/"):
        raise ValueError("The file is outside of the folder")
    return path


def allowed_url(url, hosts):
    parts = urlsplit(url)
    return parts.scheme == "https" and parts.hostname in hosts


print(comment_html("Ada", "I <3 tea"))
print(safe_path("/files", "a/../b.txt"))
--- check HTML is harmless
return comment_html('<i>', '<script>x</script>') == '<p><b>&lt;i&gt;</b>: &lt;script&gt;x&lt;/script&gt;</p>'
> Put html.escape around both values, and not around the whole text.
--- check Good files work
return gives('safe_path("/files", "a/../b.txt")', '/files/b.txt') and gives('safe_path("/files", "x/y.txt")', '/files/x/y.txt')
> Join, and then use normpath.
--- check You cannot climb out
return raises('safe_path("/files", "../etc/passwd")', ValueError) and raises('safe_path("/files", "/etc/passwd")', ValueError) and raises('safe_path("/files", "../files-secret/x")', ValueError)
> /files-secret also starts with /files. So compare with the root and a slash after it.
--- check Only known hosts
h = ['api.example.com']
return allowed_url('https://api.example.com/x', h) is True and allowed_url('http://api.example.com', h) is False and allowed_url('https://evil.com/api.example.com', h) is False and allowed_url('https://api.example.com@evil.com/', h) is False
> Do not search in the text. urlsplit(url).hostname gives the real host.
--- hint
`html.escape(name)` and `html.escape(text)` go into the braces.
--- hint
`path = posixpath.normpath(posixpath.join(root, name))`, and then `path.startswith(root + "/")`.
--- hint
`parts.scheme == "https" and parts.hostname in hosts`
"""#)
}
