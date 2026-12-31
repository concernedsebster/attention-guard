extension Course {
    static let engineering = chapter("Think like an engineer", #"""
=== bigo | Why is it slow?
--- text
Code that is fast with 10 items can hang with a million. What counts is how the work **grows**. Engineers write this as **Big O**.

O(1): the work stays the same. A dictionary or a set finds a key in one step. O(n): the work grows with the data, as in one loop. O(n²): a loop in a loop. With 10 000 items, that is 100 million steps.

`in` on a list is a hidden loop, because Python looks at each item. `in` on a set is one step.
--- code
def steps_with_list(count):
    return count * count

def steps_with_set(count):
    return count

print(steps_with_list(10000))
print(steps_with_set(10000))
--- prints
100000000
10000
--- text
The usual cure: make a dictionary or a set first, with one loop. Then look things up in it, with a second loop.
--- task
join_orders is correct, but too slow. For each order, it searches the whole list of users. Make it fast with a dictionary, and keep the result the same. An order without a known user gets the name None.
--- start
def join_orders(orders, users):
    result = []
    for order in orders:
        name = None
        for user in users:
            if user["id"] == order["user_id"]:
                name = user["name"]
        result.append({"id": order["id"], "name": name})
    return result


print(join_orders([{"id": 1, "user_id": 7}], [{"id": 7, "name": "Ada"}]))
--- answer
def join_orders(orders, users):
    names = {user["id"]: user["name"] for user in users}
    return [{"id": order["id"], "name": names.get(order["user_id"])} for order in orders]


print(join_orders([{"id": 1, "user_id": 7}], [{"id": 7, "name": "Ada"}]))
--- check The result is the same
return gives('join_orders([{"id": 1, "user_id": 7}, {"id": 2, "user_id": 9}], [{"id": 7, "name": "Ada"}])', [{'id': 1, 'name': 'Ada'}, {'id': 2, 'name': None}])
> get gives None for a key that is not there.
--- check It goes through the users only once
class Counted(list):
    rounds = 0
    def __iter__(self):
        Counted.rounds += 1
        return super().__iter__()
users = Counted([{'id': n, 'name': str(n)} for n in range(50)])
join_orders([{'id': n, 'user_id': n} for n in range(50)], users)
return Counted.rounds == 1
> The loop over the users must stand outside of the loop over the orders.
--- hint
Before the loop over the orders, make a dictionary from id to name.
--- hint
`names = {user["id"]: user["name"] for user in users}`
--- hint
For each order, the name is `names.get(order["user_id"])`.
=== twosum | Remember what you saw
--- text
Many hard questions get easy when you go through the data once, and remember what you saw.

Example: is there a pair of numbers with a difference of 2? For each number, ask if its partner was already there.
--- code
def has_pair(numbers):
    seen = set()
    for number in numbers:
        if number - 2 in seen or number + 2 in seen:
            return True
        seen.add(number)
    return False

print(has_pair([10, 3, 5]))
--- prints
True
--- text
A loop in a loop would compare every number with every other. This version needs one loop.

If you also need to know **where** you saw it, use a dictionary from the value to its place.
--- task
This is the most famous interview question. Write two_sum(numbers, target). It returns the places of two different numbers that add up to the target, as a tuple with the smaller place first. Return None if there is no such pair. Use only one loop.
--- start
def two_sum(numbers, target):
    places = {}
    for place, number in enumerate(numbers):
        pass
    return None


print(two_sum([2, 7, 11, 15], 9))
--- answer
def two_sum(numbers, target):
    places = {}
    for place, number in enumerate(numbers):
        partner = target - number
        if partner in places:
            return places[partner], place
        places[number] = place
    return None


print(two_sum([2, 7, 11, 15], 9))
--- check It finds the pair
return gives('two_sum([2, 7, 11, 15], 9)', (0, 1)) and gives('two_sum([3, 1, 4], 5)', (1, 2))
> For each number, the partner is target - number.
--- check It does not use one number twice
return gives('two_sum([5, 1, 2], 10)', None) and gives('two_sum([5, 5], 10)', (0, 1))
> Look for the partner first. Store the number after that.
--- check It is fast
import time
t = time.perf_counter()
r = two_sum(list(range(20000)), -1)
return r is None and time.perf_counter() - t < 0.5
> A second loop makes it slow. in on a dictionary needs only one step.
--- hint
Which number do you need to reach the target? Is it already in places?
--- hint
`partner = target - number`
--- hint
`if partner in places: return places[partner], place`. Below it: `places[number] = place`.
=== binary | Halve it
--- text
How do you find a name in a phone book? You open the middle, and drop the half where it cannot be. This is **binary search**. With a million entries, it needs only 20 steps. The data must be sorted.

Growth like this is O(log n). Databases find rows in an index in a similar way.
--- code
steps = 0
size = 1000000
while size > 1:
    size = size // 2
    steps += 1
print(steps)
--- prints
19
--- text
Keep two borders, `low` and `high`. Look at the middle. If the value there is too small, move `low` behind it. If it is too large, move `high` before it. Stop when the borders cross.
--- task
Write find(numbers, wanted) for a sorted list. It returns the place of the number, or -1. Do not use in or index.
--- start
def find(numbers, wanted):
    low = 0
    high = len(numbers) - 1
    while low <= high:
        middle = (low + high) // 2
        # Found it? Too small? Too large?
        break
    return -1


print(find([1, 4, 7, 9], 7))
--- answer
def find(numbers, wanted):
    low = 0
    high = len(numbers) - 1
    while low <= high:
        middle = (low + high) // 2
        if numbers[middle] == wanted:
            return middle
        if numbers[middle] < wanted:
            low = middle + 1
        else:
            high = middle - 1
    return -1


print(find([1, 4, 7, 9], 7))
--- check It finds each number
return all(find([1, 4, 7, 9, 12], v) == i for i, v in enumerate([1, 4, 7, 9, 12]))
> After a miss, the middle itself is done. So the new border is middle + 1 or middle - 1.
--- check A missing number gives -1
return gives('find([1, 4, 7], 5)', -1) and gives('find([], 5)', -1) and gives('find([1], 2)', -1)
> The loop must end when low is larger than high.
--- check It needs few steps
class L(list):
    reads = 0
    def __getitem__(self, i):
        L.reads += 1
        return super().__getitem__(i)
return find(L(range(100000)), 77777) == 77777 and L.reads <= 60
> Look only at the middle, and not at each number.
--- hint
There are three cases: the same, smaller, larger.
--- hint
If `numbers[middle] < wanted`, the number is on the right: `low = middle + 1`.
--- hint
Take the break out. Then return middle when it fits.
=== stack | Last in, first out
--- text
A **stack** is a pile of plates. You put things on top, and take them from the top. A list does this: `append` puts, and `pop` takes the last one.
--- code
pile = []
pile.append("a")
pile.append("b")
print(pile.pop())
print(pile[-1])
--- prints
b
a
--- text
Python uses a stack for function calls: the last one that started must end first. That is what you see in a long error message.

A stack fits everything with a start and an end inside of each other, such as brackets, HTML or folders.
--- task
Write is_balanced(text). It is True if each bracket (, [ and { has its partner in the right order. "(a[b])" is fine. "(]" and "(()" are not. Other signs do not matter.
--- start
PARTNER = {")": "(", "]": "[", "}": "{"}


def is_balanced(text):
    pile = []
    for sign in text:
        pass
    return True


print(is_balanced("(a[b])"))
print(is_balanced("([)]"))
--- answer
PARTNER = {")": "(", "]": "[", "}": "{"}


def is_balanced(text):
    pile = []
    for sign in text:
        if sign in PARTNER.values():
            pile.append(sign)
        elif sign in PARTNER:
            if not pile or pile.pop() != PARTNER[sign]:
                return False
    return not pile


print(is_balanced("(a[b])"))
print(is_balanced("([)]"))
--- check Good texts are True
return gives('is_balanced("(a[b]{c})")', True) and gives('is_balanced("")', True) and gives('is_balanced("abc")', True)
> Skip all signs that are no brackets.
--- check The wrong partner is False
return gives('is_balanced("(]")', False) and gives('is_balanced("([)]")', False)
> A closing bracket must fit the one on top of the pile.
--- check Too many brackets are False
return gives('is_balanced("(()")', False) and gives('is_balanced("())")', False) and gives('is_balanced("]")', False)
> At the end, the pile must be empty. And pop on an empty pile stops the program, so ask first.
--- hint
Put an opening bracket on the pile. For a closing one, take the top and compare.
--- hint
`if not pile or pile.pop() != PARTNER[sign]: return False`
--- hint
The last line is `return not pile`.
=== queue | First come, first served
--- text
A **queue** is a line of people. You join at the end, and the first one leaves first. Use `deque`, because taking from the front of a list is slow.
--- code
from collections import deque

line = deque(["ada", "bo"])
line.append("eve")
print(line.popleft())
print(len(line))
--- prints
ada
2
--- text
Many things are a **graph**: people who know people, pages with links, services that call services. A dictionary from each one to its neighbors describes it.

To find the shortest way, go out in circles: first all neighbors, then their neighbors. A queue gives this order. A set of places that you saw stops you from walking in circles. This is **breadth-first search**.
--- task
Write distance(graph, start, goal), which returns the smallest number of steps from start to goal, 0 for the same place, or None if there is no way.
--- start
from collections import deque


def distance(graph, start, goal):
    seen = {start}
    line = deque([(start, 0)])
    while line:
        place, steps = line.popleft()
        # Is this the goal? If not, add its new neighbors.
    return None


FRIENDS = {"ada": ["bo", "eve"], "bo": ["ada", "zed"], "eve": [], "zed": ["kim"]}
print(distance(FRIENDS, "ada", "kim"))
--- answer
from collections import deque


def distance(graph, start, goal):
    seen = {start}
    line = deque([(start, 0)])
    while line:
        place, steps = line.popleft()
        if place == goal:
            return steps
        for neighbor in graph.get(place, []):
            if neighbor not in seen:
                seen.add(neighbor)
                line.append((neighbor, steps + 1))
    return None


FRIENDS = {"ada": ["bo", "eve"], "bo": ["ada", "zed"], "eve": [], "zed": ["kim"]}
print(distance(FRIENDS, "ada", "kim"))
--- check It counts the steps
return gives('distance(FRIENDS, "ada", "ada")', 0) and gives('distance(FRIENDS, "ada", "eve")', 1) and gives('distance(FRIENDS, "ada", "kim")', 3)
> Each neighbor gets the steps of its place plus one.
--- check It takes the shortest way
return distance({1: [2, 5], 2: [3], 3: [4], 4: [5], 5: []}, 1, 5) == 1
> popleft takes the oldest one, and so the nearest. pop would take the newest.
--- check No way gives None, and circles end
return gives('distance(FRIENDS, "eve", "ada")', None) and distance({1: [2], 2: [1]}, 1, 9) is None
> Add a neighbor only if it is not in seen. Use graph.get(place, []) for a place without an entry.
--- hint
If place is the goal, return steps.
--- hint
`for neighbor in graph.get(place, []):` and then `if neighbor not in seen:`.
--- hint
For a new neighbor: `seen.add(neighbor)` and `line.append((neighbor, steps + 1))`.
=== recursion | A function that calls itself
--- text
Some data contains itself: a folder has folders, a comment has answers, and JSON has JSON. A function that calls itself fits this shape. This is **recursion**.

It needs two parts: a simple case that ends it, and a step that makes the problem smaller.
--- code
def total(folder):
    size = folder["size"]
    for child in folder["children"]:
        size += total(child)
    return size

photos = {"size": 5, "children": []}
print(total({"size": 1, "children": [photos, photos]}))
--- prints
11
--- text
Trust the function: when you write `total(child)`, act as if it already works. Without a simple case, Python stops with a RecursionError after about 1000 calls.
--- task
Settings often come as dictionaries in dictionaries. Write flatten(data), which returns one flat dictionary with dots in the keys. {"db": {"host": "x", "port": 1}, "debug": True} becomes {"db.host": "x", "db.port": 1, "debug": True}. It must work for any depth.
--- start
def flatten(data):
    flat = {}
    for key, value in data.items():
        flat[key] = value
    return flat


print(flatten({"db": {"host": "x", "port": 1}, "debug": True}))
--- answer
def flatten(data):
    flat = {}
    for key, value in data.items():
        if isinstance(value, dict):
            for inner, deep in flatten(value).items():
                flat[f"{key}.{inner}"] = deep
        else:
            flat[key] = value
    return flat


print(flatten({"db": {"host": "x", "port": 1}, "debug": True}))
--- check Flat data stays the same
return gives('flatten({"a": 1, "b": [1, 2]})', {'a': 1, 'b': [1, 2]}) and gives('flatten({})', {})
> Only a dictionary goes deeper. isinstance(value, dict) tells you.
--- check One level
return gives('flatten({"db": {"host": "x", "port": 1}, "debug": True})', {'db.host': 'x', 'db.port': 1, 'debug': True})
> Flatten the inner dictionary first, and then put the key in front of each result.
--- check Any depth
return gives('flatten({"a": {"b": {"c": {"d": 1}}, "e": 2}})', {'a.b.c.d': 1, 'a.e': 2})
> The function must call itself for the inner dictionary.
--- hint
The simple case is a value that is no dictionary. It goes into flat, as now.
--- hint
For a dictionary: `for inner, deep in flatten(value).items():`.
--- hint
Then store it with `flat[f"{key}.{inner}"] = deep`.
=== heap | Only the top
--- text
Which are the 10 slowest of a million requests? Sorting everything is more work than you need. A **heap** keeps the smallest item always at the front, and adds or takes in very few steps.
--- code
import heapq

heap = []
for number in [5, 1, 8]:
    heapq.heappush(heap, number)
print(heapq.heappop(heap))
print(heapq.nlargest(2, [5, 1, 8]))
--- prints
1
[8, 5]
--- text
With tuples, the first value decides. So a heap is a good **priority queue**: the most urgent job comes out first.

For jobs with the same priority, the oldest must come first. Put a counter as the second value. It also stops Python from comparing the jobs themselves, which can fail.
--- task
Write a class JobQueue. add(job, priority) stores a job. next() removes and returns the job with the smallest priority number. For the same priority, the first one added comes first. An empty queue returns None. A job can be a dictionary.
--- start
import heapq


class JobQueue:
    def __init__(self):
        self.heap = []
        self.count = 0

    def add(self, job, priority):
        pass

    def next(self):
        pass


jobs = JobQueue()
jobs.add("send newsletter", 9)
jobs.add("reset password", 1)
print(jobs.next())
--- answer
import heapq


class JobQueue:
    def __init__(self):
        self.heap = []
        self.count = 0

    def add(self, job, priority):
        heapq.heappush(self.heap, (priority, self.count, job))
        self.count += 1

    def next(self):
        if not self.heap:
            return None
        return heapq.heappop(self.heap)[2]


jobs = JobQueue()
jobs.add("send newsletter", 9)
jobs.add("reset password", 1)
print(jobs.next())
--- check The most urgent job comes first
q = JobQueue()
for j, p in [('c', 3), ('a', 1), ('b', 2)]: q.add(j, p)
return [q.next(), q.next(), q.next()] == ['a', 'b', 'c']
> Push a tuple that starts with the priority. Return only the job.
--- check The same priority keeps the order
q = JobQueue()
for j in ['z', 'a', 'm']: q.add(j, 5)
return [q.next(), q.next(), q.next()] == ['z', 'a', 'm']
> The second value of the tuple is self.count, which grows with each job.
--- check Jobs can be dictionaries
q = JobQueue()
q.add({'id': 1}, 1)
q.add({'id': 2}, 1)
return q.next() == {'id': 1}
> Python cannot compare two dictionaries. The counter decides before it needs to.
--- check An empty queue gives None
return JobQueue().next() is None
> Look at the heap before you pop.
--- hint
The tuple has three values: priority, count, job.
--- hint
`heapq.heappush(self.heap, (priority, self.count, job))`, and then add one to the count.
--- hint
`heapq.heappop(self.heap)[2]` is the job.
=== memo | Do it only once
--- text
If a function gives the same result for the same input, you can remember the result. This is **caching**. It is one of the strongest ways to make a system fast.
--- code
cache = {}

def square(number):
    if number not in cache:
        print("working")
        cache[number] = number * number
    return cache[number]

print(square(4))
print(square(4))
--- prints
working
16
16
--- text
Python has this as a decorator: the line `@lru_cache(maxsize=None)` above a function. A later lesson shows how decorators work.

Caching changes what is possible. How many ways are there to climb 40 stairs with steps of 1 or 2? The last step was 1 or 2, so `ways(n) = ways(n - 1) + ways(n - 2)`. Without a cache, this needs hundreds of millions of calls. With one, it needs 40.
--- task
Write change(amount, coins). It returns the smallest number of coins that make the amount, or None if it is impossible. You can use each coin many times. Hint: the best way for an amount is one coin plus the best way for the rest. It must be fast for an amount of 300, so remember the results.
--- start
def change(amount, coins, cache=None):
    if cache is None:
        cache = {}
    if amount == 0:
        return 0
    # Try each coin as the last one. Remember the best result.


print(change(11, [1, 5, 6]))
--- answer
def change(amount, coins, cache=None):
    if cache is None:
        cache = {}
    if amount == 0:
        return 0
    if amount in cache:
        return cache[amount]
    best = None
    for coin in coins:
        if coin <= amount:
            rest = change(amount - coin, coins, cache)
            if rest is not None and (best is None or rest + 1 < best):
                best = rest + 1
    cache[amount] = best
    return best


print(change(11, [1, 5, 6]))
--- check Small amounts
return gives('change(0, [1, 5])', 0) and gives('change(7, [1, 5])', 3)
> For each coin that fits: 1 + change(amount - coin, coins, cache).
--- check The largest coin is not always best
return gives('change(12, [1, 6, 9])', 2) and gives('change(11, [1, 5, 6])', 2)
> Try all coins, and keep the smallest result.
--- check Impossible gives None
return gives('change(3, [2])', None) and gives('change(7, [5, 4])', None)
> The rest can be impossible too. Then skip this coin.
--- check It is fast
return gives('change(300, [1, 7, 10, 25])', 12)
> Store the result in cache before you return it, and look there first.
--- hint
After the case for 0, write `if amount in cache: return cache[amount]`.
--- hint
Go through the coins. If the coin is not larger than the amount, ask for the rest, and give the same cache to the call.
--- hint
Keep `best = None`, and replace it when `rest is not None and (best is None or rest + 1 < best)`.
=== intervals | Do they overlap?
--- text
Bookings, opening hours, meetings: many problems are about time ranges. Two ranges overlap if each starts before the other ends.
--- code
def overlap(a, b):
    return a[0] < b[1] and b[0] < a[1]

print(overlap((9, 11), (10, 12)))
print(overlap((9, 10), (10, 12)))
--- prints
True
False
--- text
A meeting that ends at 10 does not touch one that starts at 10.

For many ranges, **sort them by their start**. Then each range can only touch the one before it. Sorting first makes a surprising number of problems easy.
--- task
Write merge(ranges). It joins ranges that overlap or touch, and returns them in order, as tuples. [(9, 10), (13, 15), (10, 12)] becomes [(9, 12), (13, 15)]. Do not change the list that you get. Then write can_book(ranges, start, end), which is True if the new range overlaps none. Touching is fine there.
--- start
def merge(ranges):
    result = []
    for start, end in sorted(ranges):
        result.append((start, end))
    return result


def can_book(ranges, start, end):
    pass


print(merge([(9, 10), (13, 15), (10, 12)]))
print(can_book([(9, 10)], 10, 11))
--- answer
def merge(ranges):
    result = []
    for start, end in sorted(ranges):
        if result and start <= result[-1][1]:
            result[-1] = (result[-1][0], max(result[-1][1], end))
        else:
            result.append((start, end))
    return result


def can_book(ranges, start, end):
    for other_start, other_end in ranges:
        if start < other_end and other_start < end:
            return False
    return True


print(merge([(9, 10), (13, 15), (10, 12)]))
print(can_book([(9, 10)], 10, 11))
--- check Ranges that touch or overlap are joined
return gives('merge([(9, 10), (13, 15), (10, 12)])', [(9, 12), (13, 15)]) and gives('merge([(1, 5), (2, 7)])', [(1, 7)])
> Compare the start with the end of the last range in result.
--- check A range inside of another one disappears
return gives('merge([(1, 10), (2, 3)])', [(1, 10)]) and gives('merge([])', [])
> The new end is the larger of the two ends.
--- check can_book knows what is free
return gives('can_book([(9, 10), (12, 14)], 10, 12)', True) and gives('can_book([(9, 10), (12, 14)], 11, 13)', False) and gives('can_book([(9, 17)], 10, 11)', False) and gives('can_book([], 1, 2)', True)
> The lesson has the condition for two ranges that overlap.
--- hint
The last range is `result[-1]`, and its end is `result[-1][1]`. Check first that result is not empty.
--- hint
To join: `result[-1] = (result[-1][0], max(result[-1][1], end))`.
--- hint
In can_book, return False in the loop at the first overlap, and True after the loop.
"""#)
}
