extension Course {
    static let firstSteps = chapter("First steps", #"""
=== print | Say something
--- text
A program is a list of orders. Python follows them from the top to the bottom, one line at a time.
The order `print` shows something on the screen. Text goes between quotes, so Python knows that it is text and not an order. Such a piece of text is called a **string**.
--- code
print("Good morning")
print("Time for coffee")
--- prints
Good morning
Time for coffee
--- text
A line that starts with `#` is a comment. Python skips it. Comments are notes for people.
--- code
# This line does nothing.
print("This one does")
--- prints
This one does
--- task
Print three lines, in this order: Hello, then I am learning Python, then One step at a time.
--- start
# Print the three lines here.
print("Hello")
--- answer
print("Hello")
print("I am learning Python")
print("One step at a time")
--- check The first line is Hello
return out.splitlines()[:1] == ['Hello']
> The first line must say Hello, with a capital H and nothing else.
--- check All three lines show, in order
return prints('Hello', 'I am learning Python', 'One step at a time')
> Each line needs its own print. Check the capital letters and the spaces.
--- hint
You need `print` three times, one below the other.
--- hint
Copy the shape of the first line: the word print, a parenthesis, a quote, your text, a quote, a parenthesis.
--- hint
The second line is `print("I am learning Python")`.
=== variables | Give things a name
--- text
A **variable** is a name for a value. The sign `=` means "remember this under that name".
--- code
city = "Lisbon"
print(city)
--- prints
Lisbon
--- text
To put a value into a text, write an `f` before the first quote, and the name between curly braces. This is an **f-string**. You will use it every day.
--- code
city = "Lisbon"
days = 4
print(f"{days} days in {city}")
--- prints
4 days in Lisbon
--- text
Text needs quotes. Numbers do not. Python keeps the two apart: `"4"` is a text, and `4` is a number.
--- task
Make a variable called name with the text Ada, and one called age with the number 36. Then use both in an f-string to print: Ada is 36 years old
--- start
# 1. Make name and age.

# 2. Print the sentence with an f-string.
--- answer
name = "Ada"
age = 36
print(f"{name} is {age} years old")
--- check name is the text Ada
return gives('name', 'Ada')
> Write name, an equals sign, and the text in quotes.
--- check age is the number 36
return gives('age', 36)
> A number has no quotes.
--- check The sentence prints
return prints('Ada is 36 years old')
> Compare every letter and space with the sentence in the task.
--- check The sentence uses the variables
return '{name}' in code.replace(' ', '') and '{age}' in code.replace(' ', '')
> Put the names in curly braces inside the text, and an f before the first quote.
--- hint
Do the first part first: two lines with an equals sign.
--- hint
An f-string looks like this: `f"I live in {city}"`.
--- hint
The last line starts with `print(f"{name} is `. Finish it.
=== math | Let it calculate
--- text
Python calculates with `+`, `-`, `*` and `/`. You can use variables in place of numbers, and keep the result in a new one.
--- code
price = 20
amount = 3
total = price * amount
print(total)
--- prints
60
--- text
`round(number, 2)` keeps two decimals. This is useful for money.
--- code
print(round(10 / 3, 2))
--- prints
3.33
--- text
The names make code easy to read. `price * amount` explains itself. `20 * 3` does not.
--- task
A dinner costs 84.50. Add a tip of 20 percent, and share the total between 3 people. Keep the results in tip, total and each. Round each to two decimals, and print it.
--- start
bill = 84.50
people = 3

# Calculate tip, total and each.
--- answer
bill = 84.50
people = 3

tip = bill * 0.2
total = bill + tip
each = round(total / people, 2)
print(each)
--- check tip is 20 percent of the bill
return round(tip, 2) == 16.9
> 20 percent of a number is that number times 0.2.
--- check total is the bill and the tip
return round(total, 2) == 101.4
> Add the two variables.
--- check each is one share, with two decimals
return gives('each', 33.8)
> Divide the total by the people, and put round around it.
--- check It prints the share
return prints('33.8')
> Print the variable each. Python writes 33.80 as 33.8.
--- hint
Make one line for each result. Each line can use the line before it.
--- hint
`tip = bill * 0.2` is the first one.
--- hint
The last calculation is `round(total / people, 2)`.
=== functions | Teach it a trick
--- text
A **function** is a trick with a name. You write it one time, and use it many times. `def` starts it. The names in the parentheses are the values that it needs.
--- code
def double(number):
    return number * 2

print(double(4))
print(double(10))
--- prints
8
20
--- text
The lines that belong to the function start with four spaces. Python uses this space to see what is inside.
`return` gives the result back to the place that asked for it. This is different from `print`, which only shows something. A server uses `return` all the time, because the next step needs the value.
--- task
Write a function greet(name) that returns a text. greet("Ada") must return: Hello, Ada! Then write shout(text) that returns the text in capital letters with an exclamation mark at the end. text.upper() makes capital letters.
--- start
def greet(name):
    # Return the greeting.
    pass


# Write shout(text) here.


print(greet("Ada"))
--- answer
def greet(name):
    return f"Hello, {name}!"


def shout(text):
    return text.upper() + "!"


print(greet("Ada"))
print(shout("well done"))
--- check greet works for Ada
return gives('greet("Ada")', 'Hello, Ada!')
> The function must give the text back with return. print only shows it, and pass does nothing.
--- check greet works for every name
return gives('greet("Grace")', 'Hello, Grace!')
> Use the variable name, and not the text Ada.
--- check shout makes it loud
return gives('shout("wake up")', 'WAKE UP!')
> Start with def shout(text): and return one text.
--- hint
In greet, take the word pass away and return an f-string.
--- hint
`return f"Hello, {name}!"` is the whole trick.
--- hint
For shout: `text.upper() + "!"` puts two texts together.
=== conditions | Make a decision
--- text
`if` runs its lines only when something is true. `elif` tries another condition, and `else` takes the rest.
--- code
temperature = 31

if temperature > 30:
    print("Stay inside")
elif temperature > 15:
    print("Go for a walk")
else:
    print("Take a coat")
--- prints
Stay inside
--- text
You compare with `>`, `<`, `>=`, `<=`, `!=` (not the same) and `==` (the same). One `=` gives a name. Two `==` ask a question.
Python reads from the top and stops at the first condition that is true. So the order matters.
--- task
Websites answer with a number. Write describe(status): 200 to 299 returns "ok", 400 to 499 returns "your mistake", 500 and above returns "our mistake", and everything else returns "unknown".
--- start
def describe(status):
    if status >= 500:
        return "our mistake"
    # Add the other cases.


print(describe(200))
print(describe(404))
--- answer
def describe(status):
    if status >= 500:
        return "our mistake"
    elif status >= 400:
        return "your mistake"
    elif 200 <= status < 300:
        return "ok"
    else:
        return "unknown"


print(describe(200))
print(describe(404))
--- check 200 to 299 is ok
return gives('describe(200)', 'ok') and gives('describe(299)', 'ok')
> Python lets you write 200 <= status < 300.
--- check 400 to 499 is your mistake
return gives('describe(404)', 'your mistake') and gives('describe(499)', 'your mistake')
> 404 is the most famous one: the page does not exist.
--- check 500 and above is our mistake
return gives('describe(500)', 'our mistake') and gives('describe(503)', 'our mistake')
> This case is already there. Did it change?
--- check Everything else is unknown
return gives('describe(302)', 'unknown') and gives('describe(100)', 'unknown')
> The numbers 100 and 302 are in none of the groups. else catches them.
--- hint
Go down from the largest number. After 500, ask for 400 or more.
--- hint
When Python gets to the second condition, the status is already below 500. So `elif status >= 400:` is enough.
--- hint
Then `elif 200 <= status < 300:` and at the end `else:`.
=== booleans | Yes, no, and both
--- text
A comparison gives `True` or `False`. These two values are called **booleans**. You can keep them in a variable, and return them.
--- code
age = 20
is_adult = age >= 18
print(is_adult)
--- prints
True
--- text
`and` needs both sides. `or` needs one of them. `not` turns the answer around.
--- code
has_ticket = True
is_late = False
print(has_ticket and not is_late)
print(is_late or has_ticket)
--- prints
True
True
--- text
Python also treats some values as no: `0`, an empty text, an empty list and `None`. `None` means "nothing here".

You do not need `if ready: return True else: return False`. Just write `return ready`.
--- task
Write can_enter(age, has_ticket, is_banned). A person can enter with an age of 18 or more and a ticket, but never when they are banned. Then write display_name(name), which returns the name, or "Guest" when the name is empty or None.
--- start
def can_enter(age, has_ticket, is_banned):
    pass


def display_name(name):
    pass


print(can_enter(20, True, False))
print(display_name(""))
--- answer
def can_enter(age, has_ticket, is_banned):
    return age >= 18 and has_ticket and not is_banned


def display_name(name):
    return name or "Guest"


print(can_enter(20, True, False))
print(display_name(""))
--- check An adult with a ticket can enter
return gives('can_enter(18, True, False)', True)
> 18 is old enough, so you need >= and not >.
--- check Everybody else stays outside
return gives('can_enter(17, True, False)', False) and gives('can_enter(30, False, False)', False) and gives('can_enter(30, True, True)', False)
> All three things must be right. Join them with and. Use not for the ban.
--- check An empty name becomes Guest
return gives('display_name("Ada")', 'Ada') and gives('display_name("")', 'Guest') and gives('display_name(None)', 'Guest')
> An empty text and None both count as no.
--- hint
You can return the whole condition in one line.
--- hint
`return age >= 18 and has_ticket and not is_banned`
--- hint
`or` gives the first value that counts as yes: `return name or "Guest"`.
=== lists | Many things in a row
--- text
A **list** keeps many values in order, between square brackets. A `for` loop takes them one by one.
--- code
cities = ["Lisbon", "Oslo", "Kyoto"]

for city in cities:
    print(f"Hello, {city}")
--- prints
Hello, Lisbon
Hello, Oslo
Hello, Kyoto
--- text
`append` puts something at the end. `len` counts. To collect results, start with an empty list and fill it in the loop.
--- code
lengths = []
for word in ["tea", "coffee"]:
    lengths.append(len(word))
print(lengths)
--- prints
[3, 6]
--- text
The first place has the number 0, so `cities[0]` is Lisbon.
--- task
Write only_long(words, size). It returns a new list with the words that have at least size letters, in the same order.
--- start
def only_long(words, size):
    result = []
    # Go through the words, and keep the long ones.

    return result


print(only_long(["tea", "coffee", "water"], 5))
--- answer
def only_long(words, size):
    result = []
    for word in words:
        if len(word) >= size:
            result.append(word)
    return result


print(only_long(["tea", "coffee", "water"], 5))
--- check It keeps the long words
return gives('only_long(["tea", "coffee", "water"], 5)', ['coffee', 'water'])
> Water has exactly 5 letters, and it must stay. At least means >=.
--- check The size can change
return gives('only_long(["a", "to", "sea"], 2)', ['to', 'sea'])
> Compare with the variable size, and not with the number 5.
--- check No long words gives an empty list
return gives('only_long(["a"], 3)', []) and gives('only_long([], 3)', [])
> Return the list also when nothing went into it. The return must stand after the loop.
--- hint
You need a loop, and an if inside of it.
--- hint
`for word in words:` and then `if len(word) >= size:`.
--- hint
The line inside the if is `result.append(word)`. Each step inward adds four spaces.
=== slices | Take a piece
--- text
Each place in a list or a text has a number, and the first is 0. A minus counts from the end.
--- code
letters = ["a", "b", "c", "d"]
print(letters[0], letters[-1])
print("Python"[1])
--- prints
a d
y
--- text
A **slice** takes a piece: `[start:end]`. The start is in, and the end is out. If you leave one away, it goes all the way.
--- code
letters = ["a", "b", "c", "d"]
print(letters[1:3])
print(letters[:2])
print(letters[-2:])
--- prints
['b', 'c']
['a', 'b']
['c', 'd']
--- text
`letters[9]` stops the program with an IndexError, because there is no such place. A slice never does. It gives what is there.
--- task
Write first_and_last(items), which returns a new list with the first and the last item. Write preview(text, size): if the text is longer than size, return the first size letters and "..." after them. If not, return the text as it is.
--- start
def first_and_last(items):
    pass


def preview(text, size):
    pass


print(first_and_last([3, 5, 8]))
print(preview("A very long story", 6))
--- answer
def first_and_last(items):
    return [items[0], items[-1]]


def preview(text, size):
    if len(text) > size:
        return text[:size] + "..."
    return text


print(first_and_last([3, 5, 8]))
print(preview("A very long story", 6))
--- check first_and_last works
return gives('first_and_last([3, 5, 8])', [3, 8]) and gives('first_and_last(["x"])', ['x', 'x'])
> Make a new list with two values in square brackets.
--- check A long text is cut
return gives('preview("A very long story", 6)', 'A very...')
> The slice is text[:size]. Add the three dots with +.
--- check A short text stays the same
return gives('preview("Hi", 6)', 'Hi') and gives('preview("Python", 6)', 'Python')
> A text with exactly size letters is not too long.
--- hint
The last item is `items[-1]`.
--- hint
`return [items[0], items[-1]]`
--- hint
In preview: `if len(text) > size:` and there `return text[:size] + "..."`. After the if, `return text`.
=== counting | Count along
--- text
`range(5)` gives the numbers 0, 1, 2, 3, 4. The end is out, as in a slice. `range(1, 4)` starts at 1.
--- code
for number in range(1, 4):
    print(number * 10)
--- prints
10
20
30
--- text
Sometimes you need the thing and its number. `enumerate` gives both. With `start=1` it counts as people do.
--- code
for place, name in enumerate(["Ada", "Bo"], start=1):
    print(f"{place}. {name}")
--- prints
1. Ada
2. Bo
--- text
`%` gives the rest of a division. `7 % 3` is 1. If the rest is 0, the number divides evenly.
--- task
This is a famous interview question. Write fizzbuzz(count). It returns a list for the numbers from 1 to count, with count included. A number that 3 divides becomes "Fizz". A number that 5 divides becomes "Buzz". If both divide it, it becomes "FizzBuzz". Every other number stays a number.
--- start
def fizzbuzz(count):
    result = []
    for number in range(count):
        result.append(number)
    return result


print(fizzbuzz(15))
--- answer
def fizzbuzz(count):
    result = []
    for number in range(1, count + 1):
        if number % 15 == 0:
            result.append("FizzBuzz")
        elif number % 3 == 0:
            result.append("Fizz")
        elif number % 5 == 0:
            result.append("Buzz")
        else:
            result.append(number)
    return result


print(fizzbuzz(15))
--- check It counts from 1 to count
return gives('len(fizzbuzz(7))', 7) and gives('fizzbuzz(2)', [1, 2])
> range starts at 0 and leaves out its end. Give it a start and a larger end.
--- check Fizz and Buzz are in the right places
return gives('fizzbuzz(6)', [1, 2, 'Fizz', 4, 'Buzz', 'Fizz'])
> number % 3 == 0 is True when 3 divides the number.
--- check 15 is FizzBuzz
return gives('fizzbuzz(15)[14]', 'FizzBuzz') and gives('fizzbuzz(30)[29]', 'FizzBuzz')
> Python stops at the first condition that is true. So the rarest case must come first.
--- hint
Repair the range first: `range(1, count + 1)`.
--- hint
You need an if, two elif and an else in the loop.
--- hint
A number that 3 and 5 divide is one that 15 divides. Start with `if number % 15 == 0:`.
=== while | Until it is done
--- text
A `for` loop goes through things that are there. A `while` loop goes on as long as a condition is true. Use it when you do not know how many rounds you need.
--- code
money = 100
years = 0
while money < 120:
    money = money * 1.1
    years += 1
print(years)
--- prints
2
--- text
`years += 1` is short for `years = years + 1`.

Something in the loop must change the condition. If nothing does, the loop never ends. Here, the app stops such code after 5 seconds. A server would hang.

`break` leaves a loop at once.
--- task
Take a number. If it is even, halve it. If it is odd, multiply it by 3 and add 1. Go on until you reach 1. Nobody knows a proof that this always ends. Write steps(number), which returns how many steps it takes. steps(1) is 0. Use // to halve, so the number stays whole.
--- start
def steps(number):
    count = 0
    # Go on while the number is not 1.

    return count


print(steps(6))
--- answer
def steps(number):
    count = 0
    while number != 1:
        if number % 2 == 0:
            number = number // 2
        else:
            number = number * 3 + 1
        count += 1
    return count


print(steps(6))
--- check 1 needs no steps
return gives('steps(1)', 0)
> The condition is checked before the first round, so the loop can run zero times.
--- check Even numbers
return gives('steps(8)', 3)
> 8, 4, 2, 1. Each arrow between them is one step.
--- check All numbers
return gives('steps(6)', 8) and gives('steps(27)', 111)
> An odd number becomes number * 3 + 1. Count both kinds of step.
--- hint
Start with `while number != 1:`.
--- hint
`number % 2 == 0` is True for even numbers. Store the new value under the same name.
--- hint
The line `count += 1` belongs into the while, but not into the if or the else.
=== dicts | Things with labels
--- text
A **dictionary** keeps values under labels. The label is called a key. Almost everything that a server sends or gets has this shape.
--- code
user = {"name": "Ada", "age": 36}
print(user["name"])

user["city"] = "London"
print(user)
--- prints
Ada
{'name': 'Ada', 'age': 36, 'city': 'London'}
--- text
If a key is missing, `user["email"]` stops the program. `user.get("email", "none")` gives a second choice instead.
--- code
user = {"name": "Ada"}
print(user.get("email", "none"))
--- prints
none
--- text
Counting is a classic use: the key is the thing, and the value is how often you saw it.
--- task
Write count_words(text). It returns a dictionary with each word and how often it is there. text.split() cuts a text into a list of words.
--- start
def count_words(text):
    counts = {}
    for word in text.split():
        # Add one to the count of this word.
        pass
    return counts


print(count_words("to be or not to be"))
--- answer
def count_words(text):
    counts = {}
    for word in text.split():
        counts[word] = counts.get(word, 0) + 1
    return counts


print(count_words("to be or not to be"))
--- check A new word counts as 1
return gives('count_words("hello")', {'hello': 1})
> The word is not in the dictionary at first. get can give a 0 in that case.
--- check Words that repeat count up
return gives('count_words("to be or not to be")', {'to': 2, 'be': 2, 'or': 1, 'not': 1})
> Take the old count, add one, and store it under the same word.
--- check An empty text gives an empty dictionary
return gives('count_words("")', {})
> Return counts after the loop.
--- hint
For each word you need the old count. What is it for a new word?
--- hint
`counts.get(word, 0)` gives the old count, or 0.
--- hint
Store it again: `counts[word] = counts.get(word, 0) + 1`.
=== tuples | Two results at once
--- text
A **tuple** is a small fixed group of values, with commas between them. You can take it apart into names. This is called **unpacking**.
--- code
point = (3, 7)
x, y = point
print(x)
print(y)
--- prints
3
7
--- text
A function can return two results this way.
--- code
def split_name(full):
    first, last = full.split(" ")
    return first, last

first, last = split_name("Ada Lovelace")
print(last)
--- prints
Lovelace
--- text
`items()` on a dictionary gives tuples of key and value. So a loop can use both names.
--- code
prices = {"tea": 3, "cake": 5}
for name, price in prices.items():
    print(name, price)
--- prints
tea 3
cake 5
--- text
A tuple cannot change after you made it. A list can.
--- task
Write min_max(numbers), which returns the smallest and the largest number as a tuple. Do not use min, max or sorted, so you learn the pattern. Then write cheapest(prices), which gets a dictionary and returns the name with the lowest price.
--- start
def min_max(numbers):
    smallest = numbers[0]
    largest = numbers[0]
    # Look at each number.

    return smallest, largest


def cheapest(prices):
    pass


print(min_max([4, 9, 2]))
print(cheapest({"tea": 3, "cake": 5}))
--- answer
def min_max(numbers):
    smallest = numbers[0]
    largest = numbers[0]
    for number in numbers:
        if number < smallest:
            smallest = number
        if number > largest:
            largest = number
    return smallest, largest


def cheapest(prices):
    best = None
    for name, price in prices.items():
        if best is None or price < prices[best]:
            best = name
    return best


print(min_max([4, 9, 2]))
print(cheapest({"tea": 3, "cake": 5}))
--- check min_max finds both
return gives('min_max([4, 9, 2])', (2, 9)) and gives('min_max([5])', (5, 5)) and gives('min_max([-3, -8])', (-8, -3))
> Compare each number with the best that you know so far, and replace it when the new one wins.
--- check cheapest finds the name
return gives('cheapest({"tea": 3, "cake": 5})', 'tea') and gives('cheapest({"a": 9, "b": 1, "c": 4})', 'b')
> Go through prices.items(), and remember the name of the best one.
--- check You did it by hand
return 'min(' not in code and 'max(' not in code.replace('min_max(', '') and 'sorted(' not in code
> A loop and an if are enough here.
--- hint
"The best so far" is a pattern that you will use often: start with one value, and replace it in the loop.
--- hint
`if number < smallest: smallest = number`, and the same for the largest.
--- hint
In cheapest, start with `best = None`. The condition is `if best is None or price < prices[best]:`.
=== sets | No doubles
--- text
A **set** keeps each value only once. It has no order. It answers one question very fast: is this in there?
--- code
seen = {"tea", "cake"}
seen.add("tea")
print(len(seen))
print("cake" in seen)
--- prints
2
True
--- text
`set(...)` turns a list into a set. Two sets can be compared: `&` gives what is in both, `-` gives what is only in the first, and `|` puts them together.
--- code
monday = {"ada", "bo"}
friday = {"bo", "eve"}
print(monday & friday)
print(monday - friday)
print(sorted(monday | friday))
--- prints
{'bo'}
{'ada'}
['ada', 'bo', 'eve']
--- text
`set()` makes an empty set. `{}` makes an empty dictionary, so be careful. `sorted` turns any group into a list in order.
--- task
Write missing_skills(wanted, known). Both are lists. Return a sorted list of the skills that are wanted, but not known. Then write first_repeat(items), which returns the first item that was already there before, or None.
--- start
def missing_skills(wanted, known):
    pass


def first_repeat(items):
    seen = set()
    for item in items:
        pass
    return None


print(missing_skills(["sql", "python"], ["python"]))
print(first_repeat([1, 5, 3, 5, 1]))
--- answer
def missing_skills(wanted, known):
    return sorted(set(wanted) - set(known))


def first_repeat(items):
    seen = set()
    for item in items:
        if item in seen:
            return item
        seen.add(item)
    return None


print(missing_skills(["sql", "python"], ["python"]))
print(first_repeat([1, 5, 3, 5, 1]))
--- check missing_skills finds the gap
return gives('missing_skills(["sql", "python", "git", "sql"], ["python"])', ['git', 'sql']) and gives('missing_skills([], ["a"])', [])
> Turn both lists into sets. A minus gives the difference.
--- check first_repeat finds the first one
return gives('first_repeat([1, 5, 3, 5, 1])', 5)
> When you meet an item, ask first if it is in seen. After that, add it.
--- check No repeat gives None
return gives('first_repeat([1, 2, 3])', None) and gives('first_repeat([])', None)
> The return None must stand after the loop.
--- hint
`set(wanted) - set(known)` gives the difference.
--- hint
Put `sorted(...)` around it to get a list in order.
--- hint
In the loop: `if item in seen: return item`, and below it `seen.add(item)`.
=== debugging | Find the mistake
--- text
Everybody writes mistakes. Good programmers find them fast. An error message tells you three things: the line, the kind, and the reason. Read the last part first.
--- code
try:
    print("Total: " + 5)
except TypeError as error:
    print(error)
--- prints
can only concatenate str (not "int") to str
--- text
In words: you can join a text only with a text, and 5 is a number. (`try` and `except` catch an error. A later lesson explains them.)

These are the usual kinds. **NameError**: a name does not exist, often a typo. **TypeError**: a value has the wrong kind. **IndexError** and **KeyError**: this place or key is not there. **SyntaxError**: Python cannot read the line.

Some mistakes give no error, only a wrong result. For these, print the values in the middle, and compare them with what you expect.
--- task
This program has four mistakes. Repair it. average must return the average of the numbers. report must return a text such as: Ada scored 8.0. Change as little as you can.
--- start
def average(numbers):
    total = 0
    for number in numbers:
        total = number
    return total / len(numbrs)


def report(name, numbers)
    return name + " scored " + average(numbers)


print(report("Ada", [7, 9]))
--- answer
def average(numbers):
    total = 0
    for number in numbers:
        total += number
    return total / len(numbers)


def report(name, numbers):
    return name + " scored " + str(average(numbers))


print(report("Ada", [7, 9]))
--- check Python can read the program
return True
> Every def line ends with the same sign. Look at line 8.
--- check average runs and is correct
return gives('average([7, 9])', 8.0) and gives('average([1, 2, 3, 6])', 3.0)
> First repair the typo in a name. Then look at the loop: does it add, or does it replace?
--- check report gives the sentence
return gives('report("Ada", [7, 9])', 'Ada scored 8.0')
> str(5) turns a number into a text. An f-string also works.
--- hint
Repair one mistake, look at the output, and read the next message.
--- hint
Line 8 needs a colon at the end. Line 5 has a typo in numbers.
--- hint
The loop needs `total += number`. The report needs `str(average(numbers))`.
=== receipt | Your first program
--- text
This is the end of the first chapter. You know variables, functions, conditions, loops, lists and dictionaries. A real program puts them together.

Large tasks get easy when you cut them into small functions. Each does one thing, and has a name that says what. Then you test them one by one.
--- code
def line_total(item):
    return item["price"] * item["amount"]

print(line_total({"name": "Tea", "price": 3, "amount": 2}))
--- prints
6
--- text
`"\n".join(lines)` puts a list of texts together, with a new line between them. `f"{value:.2f}"` shows a number with two decimals.
--- code
print("\n".join(["one", "two"]))
print(f"{4.5:.2f}")
--- prints
one
two
4.50
--- task
Write subtotal(items), the sum of price times amount. Write discount(amount): 10 percent of the amount from 100 upward, or 0 below that. Write receipt(items), which returns a text with one line for each item such as "2 x Tea: 6.00", then "Discount: 0.00", then "Total: 6.00". Each line is on its own.
--- start
def subtotal(items):
    pass


def discount(amount):
    pass


def receipt(items):
    lines = []
    # Add the lines.

    return "\n".join(lines)


cart = [
    {"name": "Tea", "price": 3, "amount": 2},
    {"name": "Lamp", "price": 97, "amount": 2},
]
print(receipt(cart))
--- answer
def subtotal(items):
    total = 0
    for item in items:
        total += item["price"] * item["amount"]
    return total


def discount(amount):
    if amount >= 100:
        return amount * 0.1
    return 0


def receipt(items):
    lines = []
    for item in items:
        cost = item["price"] * item["amount"]
        lines.append(f"{item['amount']} x {item['name']}: {cost:.2f}")
    amount = subtotal(items)
    lines.append(f"Discount: {discount(amount):.2f}")
    lines.append(f"Total: {amount - discount(amount):.2f}")
    return "\n".join(lines)


cart = [
    {"name": "Tea", "price": 3, "amount": 2},
    {"name": "Lamp", "price": 97, "amount": 2},
]
print(receipt(cart))
--- check subtotal adds everything
return gives('subtotal([{"name": "Tea", "price": 3, "amount": 2}, {"name": "Cake", "price": 5, "amount": 1}])', 11) and gives('subtotal([])', 0)
> Multiply in the loop, and add to a total that starts at 0.
--- check discount starts at 100
return round(discount(100), 2) == 10 and discount(99) == 0
> 100 itself gets the discount.
--- check A small receipt is right
return gives('receipt([{"name": "Tea", "price": 3, "amount": 2}])', '2 x Tea: 6.00\nDiscount: 0.00\nTotal: 6.00')
> Compare the spaces, the colon and the two decimals.
--- check A large receipt has the discount
return gives('receipt([{"name": "Lamp", "price": 100, "amount": 2}])', '2 x Lamp: 200.00\nDiscount: 20.00\nTotal: 180.00')
> The total is the subtotal minus the discount.
--- hint
Finish subtotal and discount first, and print their results.
--- hint
A line is `f"{item['amount']} x {item['name']}: {cost:.2f}"`. Inside the text, use the other kind of quotes.
--- hint
After the loop, append two more lines: the discount and `amount - discount(amount)`.
"""#)
}
