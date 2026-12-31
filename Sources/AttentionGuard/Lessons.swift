import Foundation

/// One step of the Python course: first an idea with examples, then a challenge that uses it.
struct Lesson: Identifiable, Equatable {
    enum Block: Equatable {
        /// Text with `code` in it.
        case text(String)
        /// An example, and what it prints.
        case code(String, prints: String)
    }

    struct Check: Equatable {
        let goal: String
        /// The body of a Python function that returns True. The helpers are in `PythonRunner.harness`.
        let test: String
        /// Points at the problem without the answer.
        let nudge: String
    }

    let id: String
    let chapter: String
    let title: String
    let idea: [Block]
    let brief: String
    let starter: String
    let solution: String
    let checks: [Check]
    /// From a small push to almost the answer.
    let hints: [String]

    var number: Int { (Self.all.firstIndex { $0.id == id } ?? 0) + 1 }
    static func == (a: Self, b: Self) -> Bool { a.id == b.id }

    /// The order matters. Each lesson uses only what the lessons before it explained.
    static let all = firstSteps + realPrograms + backend + workingWithAI
}

// MARK: First steps

private let firstSteps: [Lesson] = [
    Lesson(id: "print", chapter: "First steps", title: "Say something", idea: [
        .text("A program is a list of orders. Python follows them from the top to the bottom, one line at a time."),
        .text("The order `print` shows something on the screen. Text goes between quotes, so Python knows that it is text and not an order. Such a piece of text is called a **string**."),
        .code(#"print("Good morning")"# + "\n" + #"print("Time for coffee")"#, prints: "Good morning\nTime for coffee"),
        .text("A line that starts with `#` is a comment. Python skips it. Comments are notes for people."),
        .code("# This line does nothing.\nprint(\"This one does\")", prints: "This one does"),
    ], brief: "Print three lines, in this order: Hello, then I am learning Python, then One step at a time.",
    starter: "# Print the three lines here.\nprint(\"Hello\")\n",
    solution: "print(\"Hello\")\nprint(\"I am learning Python\")\nprint(\"One step at a time\")\n",
    checks: [
        .init(goal: "The first line is Hello", test: "return out.splitlines()[:1] == ['Hello']", nudge: "The first line must say Hello, with a capital H and nothing else."),
        .init(goal: "All three lines show, in order", test: "return prints('Hello', 'I am learning Python', 'One step at a time')", nudge: "Each line needs its own print. Check the capital letters and the spaces."),
    ], hints: ["You need `print` three times, one below the other.", "Copy the shape of the first line: the word print, a parenthesis, a quote, your text, a quote, a parenthesis.", "The second line is `print(\"I am learning Python\")`."]),

    Lesson(id: "variables", chapter: "First steps", title: "Give things a name", idea: [
        .text("A **variable** is a name for a value. The sign `=` means \"remember this under that name\"."),
        .code("city = \"Lisbon\"\nprint(city)", prints: "Lisbon"),
        .text("To put a value into a text, write an `f` before the first quote, and the name between curly braces. This is an **f-string**. You will use it every day."),
        .code("city = \"Lisbon\"\ndays = 4\nprint(f\"{days} days in {city}\")", prints: "4 days in Lisbon"),
        .text("Text needs quotes. Numbers do not. Python keeps the two apart: `\"4\"` is a text, and `4` is a number."),
    ], brief: "Make a variable called name with the text Ada, and one called age with the number 36. Then use both in an f-string to print: Ada is 36 years old",
    starter: "# 1. Make name and age.\n\n# 2. Print the sentence with an f-string.\n",
    solution: "name = \"Ada\"\nage = 36\nprint(f\"{name} is {age} years old\")\n",
    checks: [
        .init(goal: "name is the text Ada", test: "return gives('name', 'Ada')", nudge: "Write name, an equals sign, and the text in quotes."),
        .init(goal: "age is the number 36", test: "return gives('age', 36)", nudge: "A number has no quotes."),
        .init(goal: "The sentence prints", test: "return prints('Ada is 36 years old')", nudge: "Compare every letter and space with the sentence in the task."),
        .init(goal: "The sentence uses the variables", test: "return '{name}' in code.replace(' ', '') and '{age}' in code.replace(' ', '')", nudge: "Put the names in curly braces inside the text, and an f before the first quote."),
    ], hints: ["Do the first part first: two lines with an equals sign.", "An f-string looks like this: `f\"I live in {city}\"`.", "The last line starts with `print(f\"{name} is `. Finish it."]),

    Lesson(id: "math", chapter: "First steps", title: "Let it calculate", idea: [
        .text("Python calculates with `+`, `-`, `*` and `/`. You can use variables in place of numbers, and keep the result in a new one."),
        .code("price = 20\namount = 3\ntotal = price * amount\nprint(total)", prints: "60"),
        .text("`round(number, 2)` keeps two decimals. This is useful for money."),
        .code("print(round(10 / 3, 2))", prints: "3.33"),
        .text("The names make code easy to read. `price * amount` explains itself. `20 * 3` does not."),
    ], brief: "A dinner costs 84.50. Add a tip of 20 percent, and share the total between 3 people. Keep the results in tip, total and each. Round each to two decimals, and print it.",
    starter: "bill = 84.50\npeople = 3\n\n# Calculate tip, total and each.\n\n",
    solution: "bill = 84.50\npeople = 3\n\ntip = bill * 0.2\ntotal = bill + tip\neach = round(total / people, 2)\nprint(each)\n",
    checks: [
        .init(goal: "tip is 20 percent of the bill", test: "return round(tip, 2) == 16.9", nudge: "20 percent of a number is that number times 0.2."),
        .init(goal: "total is the bill and the tip", test: "return round(total, 2) == 101.4", nudge: "Add the two variables."),
        .init(goal: "each is one share, with two decimals", test: "return gives('each', 33.8)", nudge: "Divide the total by the people, and put round around it."),
        .init(goal: "It prints the share", test: "return prints('33.8')", nudge: "Print the variable each. Python writes 33.80 as 33.8."),
    ], hints: ["Make one line for each result. Each line can use the line before it.", "`tip = bill * 0.2` is the first one.", "The last calculation is `round(total / people, 2)`."]),

    Lesson(id: "functions", chapter: "First steps", title: "Teach it a trick", idea: [
        .text("A **function** is a trick with a name. You write it one time, and use it many times. `def` starts it. The names in the parentheses are the values that it needs."),
        .code("def double(number):\n    return number * 2\n\nprint(double(4))\nprint(double(10))", prints: "8\n20"),
        .text("The lines that belong to the function start with four spaces. Python uses this space to see what is inside."),
        .text("`return` gives the result back to the place that asked for it. This is different from `print`, which only shows something. A server uses `return` all the time, because the next step needs the value."),
    ], brief: "Write a function greet(name) that returns a text. greet(\"Ada\") must return: Hello, Ada! Then write shout(text) that returns the text in capital letters with an exclamation mark at the end. text.upper() makes capital letters.",
    starter: "def greet(name):\n    # Return the greeting.\n    pass\n\n\n# Write shout(text) here.\n\n\nprint(greet(\"Ada\"))\n",
    solution: "def greet(name):\n    return f\"Hello, {name}!\"\n\n\ndef shout(text):\n    return text.upper() + \"!\"\n\n\nprint(greet(\"Ada\"))\nprint(shout(\"well done\"))\n",
    checks: [
        .init(goal: "greet works for Ada", test: "return gives('greet(\"Ada\")', 'Hello, Ada!')", nudge: "The function must give the text back with return. print only shows it, and pass does nothing."),
        .init(goal: "greet works for every name", test: "return gives('greet(\"Grace\")', 'Hello, Grace!')", nudge: "Use the variable name, and not the text Ada."),
        .init(goal: "shout makes it loud", test: "return gives('shout(\"wake up\")', 'WAKE UP!')", nudge: "Start with def shout(text): and return one text."),
    ], hints: ["In greet, take the word pass away and return an f-string.", "`return f\"Hello, {name}!\"` is the whole trick.", "For shout: `text.upper() + \"!\"` puts two texts together."]),

    Lesson(id: "conditions", chapter: "First steps", title: "Make a decision", idea: [
        .text("`if` runs its lines only when something is true. `elif` tries another condition, and `else` takes the rest."),
        .code("temperature = 31\n\nif temperature > 30:\n    print(\"Stay inside\")\nelif temperature > 15:\n    print(\"Go for a walk\")\nelse:\n    print(\"Take a coat\")", prints: "Stay inside"),
        .text("You compare with `>`, `<`, `>=`, `<=`, `!=` (not the same) and `==` (the same). One `=` gives a name. Two `==` ask a question."),
        .text("Python reads from the top and stops at the first condition that is true. So the order matters."),
    ], brief: "Websites answer with a number. Write describe(status): 200 to 299 returns \"ok\", 400 to 499 returns \"your mistake\", 500 and above returns \"our mistake\", and everything else returns \"unknown\".",
    starter: "def describe(status):\n    if status >= 500:\n        return \"our mistake\"\n    # Add the other cases.\n\n\nprint(describe(200))\nprint(describe(404))\n",
    solution: "def describe(status):\n    if status >= 500:\n        return \"our mistake\"\n    elif status >= 400:\n        return \"your mistake\"\n    elif 200 <= status < 300:\n        return \"ok\"\n    else:\n        return \"unknown\"\n\n\nprint(describe(200))\nprint(describe(404))\n",
    checks: [
        .init(goal: "200 to 299 is ok", test: "return gives('describe(200)', 'ok') and gives('describe(299)', 'ok')", nudge: "Python lets you write 200 <= status < 300."),
        .init(goal: "400 to 499 is your mistake", test: "return gives('describe(404)', 'your mistake') and gives('describe(499)', 'your mistake')", nudge: "404 is the most famous one: the page does not exist."),
        .init(goal: "500 and above is our mistake", test: "return gives('describe(500)', 'our mistake') and gives('describe(503)', 'our mistake')", nudge: "This case is already there. Did it change?"),
        .init(goal: "Everything else is unknown", test: "return gives('describe(302)', 'unknown') and gives('describe(100)', 'unknown')", nudge: "The numbers 100 and 302 are in none of the groups. else catches them."),
    ], hints: ["Go down from the largest number. After 500, ask for 400 or more.", "When Python gets to the second condition, the status is already below 500. So `elif status >= 400:` is enough.", "Then `elif 200 <= status < 300:` and at the end `else:`."]),

    Lesson(id: "lists", chapter: "First steps", title: "Many things in a row", idea: [
        .text("A **list** keeps many values in order, between square brackets. A `for` loop takes them one by one."),
        .code("cities = [\"Lisbon\", \"Oslo\", \"Kyoto\"]\n\nfor city in cities:\n    print(f\"Hello, {city}\")", prints: "Hello, Lisbon\nHello, Oslo\nHello, Kyoto"),
        .text("`append` puts something at the end. `len` counts. To collect results, start with an empty list and fill it in the loop."),
        .code("lengths = []\nfor word in [\"tea\", \"coffee\"]:\n    lengths.append(len(word))\nprint(lengths)", prints: "[3, 6]"),
        .text("The first place has the number 0, so `cities[0]` is Lisbon."),
    ], brief: "Write only_long(words, size). It returns a new list with the words that have at least size letters, in the same order.",
    starter: "def only_long(words, size):\n    result = []\n    # Go through the words, and keep the long ones.\n\n    return result\n\n\nprint(only_long([\"tea\", \"coffee\", \"water\"], 5))\n",
    solution: "def only_long(words, size):\n    result = []\n    for word in words:\n        if len(word) >= size:\n            result.append(word)\n    return result\n\n\nprint(only_long([\"tea\", \"coffee\", \"water\"], 5))\n",
    checks: [
        .init(goal: "It keeps the long words", test: "return gives('only_long([\"tea\", \"coffee\", \"water\"], 5)', ['coffee', 'water'])", nudge: "Water has exactly 5 letters, and it must stay. At least means >=."),
        .init(goal: "The size can change", test: "return gives('only_long([\"a\", \"to\", \"sea\"], 2)', ['to', 'sea'])", nudge: "Compare with the variable size, and not with the number 5."),
        .init(goal: "No long words gives an empty list", test: "return gives('only_long([\"a\"], 3)', []) and gives('only_long([], 3)', [])", nudge: "Return the list also when nothing went into it. The return must stand after the loop."),
    ], hints: ["You need a loop, and an if inside of it.", "`for word in words:` and then `if len(word) >= size:`.", "The line inside the if is `result.append(word)`. Each step inward adds four spaces."]),

    Lesson(id: "dicts", chapter: "First steps", title: "Things with labels", idea: [
        .text("A **dictionary** keeps values under labels. The label is called a key. Almost everything that a server sends or gets has this shape."),
        .code("user = {\"name\": \"Ada\", \"age\": 36}\nprint(user[\"name\"])\n\nuser[\"city\"] = \"London\"\nprint(user)", prints: "Ada\n{'name': 'Ada', 'age': 36, 'city': 'London'}"),
        .text("If a key is missing, `user[\"email\"]` stops the program. `user.get(\"email\", \"none\")` gives a second choice instead."),
        .code("user = {\"name\": \"Ada\"}\nprint(user.get(\"email\", \"none\"))", prints: "none"),
        .text("Counting is a classic use: the key is the thing, and the value is how often you saw it."),
    ], brief: "Write count_words(text). It returns a dictionary with each word and how often it is there. text.split() cuts a text into a list of words.",
    starter: "def count_words(text):\n    counts = {}\n    for word in text.split():\n        # Add one to the count of this word.\n        pass\n    return counts\n\n\nprint(count_words(\"to be or not to be\"))\n",
    solution: "def count_words(text):\n    counts = {}\n    for word in text.split():\n        counts[word] = counts.get(word, 0) + 1\n    return counts\n\n\nprint(count_words(\"to be or not to be\"))\n",
    checks: [
        .init(goal: "A new word counts as 1", test: "return gives('count_words(\"hello\")', {'hello': 1})", nudge: "The word is not in the dictionary at first. get can give a 0 in that case."),
        .init(goal: "Words that repeat count up", test: "return gives('count_words(\"to be or not to be\")', {'to': 2, 'be': 2, 'or': 1, 'not': 1})", nudge: "Take the old count, add one, and store it under the same word."),
        .init(goal: "An empty text gives an empty dictionary", test: "return gives('count_words(\"\")', {})", nudge: "Return counts after the loop."),
    ], hints: ["For each word you need the old count. What is it for a new word?", "`counts.get(word, 0)` gives the old count, or 0.", "Store it again: `counts[word] = counts.get(word, 0) + 1`."]),
]

// MARK: Real programs

private let realPrograms: [Lesson] = [
    Lesson(id: "records", chapter: "Real programs", title: "A list of records", idea: [
        .text("Put the last two ideas together: a list of dictionaries. A database and an API usually give you this."),
        .code("tasks = [\n    {\"title\": \"Read\", \"done\": True},\n    {\"title\": \"Walk\", \"done\": False},\n]\n\nfor task in tasks:\n    if not task[\"done\"]:\n        print(task[\"title\"])", prints: "Walk"),
        .text("`True` and `False` are Python's words for yes and no. `not` turns one into the other."),
        .text("There is a short way to build a list: a **list comprehension**. Read it from the middle: for each task, if it is done, take the title."),
        .code("tasks = [{\"title\": \"Read\", \"done\": True}, {\"title\": \"Walk\", \"done\": False}]\nprint([task[\"title\"] for task in tasks if task[\"done\"]])", prints: "['Read']"),
    ], brief: "Write active_emails(users), which returns the emails of all users with active set to True. Then write average_age(users), which returns the average age, or 0 for an empty list.",
    starter: "users = [\n    {\"email\": \"ada@example.com\", \"age\": 36, \"active\": True},\n    {\"email\": \"bob@example.com\", \"age\": 20, \"active\": False},\n    {\"email\": \"eve@example.com\", \"age\": 40, \"active\": True},\n]\n\n\ndef active_emails(users):\n    pass\n\n\ndef average_age(users):\n    pass\n\n\nprint(active_emails(users))\nprint(average_age(users))\n",
    solution: "users = [\n    {\"email\": \"ada@example.com\", \"age\": 36, \"active\": True},\n    {\"email\": \"bob@example.com\", \"age\": 20, \"active\": False},\n    {\"email\": \"eve@example.com\", \"age\": 40, \"active\": True},\n]\n\n\ndef active_emails(users):\n    return [user[\"email\"] for user in users if user[\"active\"]]\n\n\ndef average_age(users):\n    if not users:\n        return 0\n    return sum(user[\"age\"] for user in users) / len(users)\n\n\nprint(active_emails(users))\nprint(average_age(users))\n",
    checks: [
        .init(goal: "Only active users are in the list", test: "return gives('active_emails(users)', ['ada@example.com', 'eve@example.com'])", nudge: "Go through the users, look at active, and collect the email."),
        .init(goal: "The average is correct", test: "return gives('average_age(users)', 32.0)", nudge: "Add all the ages, and divide by the number of users."),
        .init(goal: "An empty list does not crash", test: "return gives('active_emails([])', []) and average_age([]) == 0", nudge: "Python cannot divide by 0. Handle the empty list before you divide."),
    ], hints: ["Both functions go through the same list. A normal for loop is fine for both.", "The comprehension is `[user[\"email\"] for user in users if user[\"active\"]]`.", "`if not users: return 0` handles the empty list. `sum(...)` adds numbers, and `len(users)` counts."]),

    Lesson(id: "strings", chapter: "Real programs", title: "Clean up the input", idea: [
        .text("People type spaces, capital letters and typos. A backend cleans the text before it uses it."),
        .code("raw = \"  Ada@Example.COM \"\nprint(raw.strip().lower())", prints: "ada@example.com"),
        .text("`strip` takes the spaces off both ends, `lower` makes small letters, `replace` swaps one piece for another, and `split` cuts at a sign. You can chain them with dots."),
        .code("print(\"a, b,c\".split(\",\"))\nprint(\"-\".join([\"2027\", \"01\", \"15\"]))", prints: "['a', ' b', 'c']\n2027-01-15"),
        .text("`in` asks if one text is inside another: `\"@\" in email`."),
    ], brief: "Write clean_tags(text). It gets tags with commas between them, and returns a list: without spaces around them, in small letters, without empty tags and without repeats. Keep the order.",
    starter: "def clean_tags(text):\n    tags = []\n    for part in text.split(\",\"):\n        # Clean the part. Add it only if it is new and not empty.\n        pass\n    return tags\n\n\nprint(clean_tags(\" Python, AI ,python,, Backend\"))\n",
    solution: "def clean_tags(text):\n    tags = []\n    for part in text.split(\",\"):\n        tag = part.strip().lower()\n        if tag and tag not in tags:\n            tags.append(tag)\n    return tags\n\n\nprint(clean_tags(\" Python, AI ,python,, Backend\"))\n",
    checks: [
        .init(goal: "Spaces and capital letters are gone", test: "return gives('clean_tags(\" Python, AI \")', ['python', 'ai'])", nudge: "Two methods do this: strip and lower."),
        .init(goal: "Empty tags are gone", test: "return gives('clean_tags(\"a,, ,b\")', ['a', 'b']) and gives('clean_tags(\"\")', [])", nudge: "Check after strip, because a tag of only spaces becomes empty. An empty text counts as False."),
        .init(goal: "Repeats are gone", test: "return gives('clean_tags(\"AI, ai ,b,AI\")', ['ai', 'b'])", nudge: "Clean the tag first, and then ask if it is already in the list."),
    ], hints: ["Keep the clean text in a new variable: `tag = part.strip().lower()`.", "`tag not in tags` is True when the tag is new.", "`if tag and tag not in tags:` checks both, and then `tags.append(tag)`."]),

    Lesson(id: "errors", chapter: "Real programs", title: "When things go wrong", idea: [
        .text("Some things fail: a text is not a number, a file is missing, a server is down. Python then raises an **exception**. Without help, the program stops."),
        .text("`try` runs the risky lines. `except` catches one kind of problem."),
        .code("try:\n    number = int(\"twelve\")\nexcept ValueError:\n    number = 0\nprint(number)", prints: "0"),
        .text("Catch only the kind that you expect. A bare `except` hides real mistakes, and you search for hours."),
        .text("With `raise` you report a problem yourself. This is better than a quiet wrong answer."),
        .code("def half(number):\n    if number < 0:\n        raise ValueError(\"The number is negative\")\n    return number / 2\n\ntry:\n    half(-1)\nexcept ValueError as error:\n    print(error)", prints: "The number is negative"),
    ], brief: "Write parse_age(text). It returns the age as a number. If the text is not a whole number, or not from 0 to 130, it raises a ValueError. Then write safe_age(text), which returns the age, or None when parse_age raises.",
    starter: "def parse_age(text):\n    age = int(text)\n    # Raise a ValueError if the age is impossible.\n    return age\n\n\ndef safe_age(text):\n    # Use parse_age, and catch the ValueError.\n    pass\n\n\nprint(safe_age(\"36\"))\nprint(safe_age(\"old\"))\n",
    solution: "def parse_age(text):\n    age = int(text)\n    if age < 0 or age > 130:\n        raise ValueError(\"The age must be from 0 to 130\")\n    return age\n\n\ndef safe_age(text):\n    try:\n        return parse_age(text)\n    except ValueError:\n        return None\n\n\nprint(safe_age(\"36\"))\nprint(safe_age(\"old\"))\n",
    checks: [
        .init(goal: "A good age comes back as a number", test: "return gives('parse_age(\"36\")', 36) and gives('parse_age(\"0\")', 0) and gives('parse_age(\"130\")', 130)", nudge: "0 and 130 are both fine."),
        .init(goal: "Impossible ages raise a ValueError", test: "return raises('parse_age(\"-1\")', ValueError) and raises('parse_age(\"200\")', ValueError)", nudge: "int accepts -1 and 200. You must check the range yourself, and use raise."),
        .init(goal: "Text raises a ValueError too", test: "return raises('parse_age(\"old\")', ValueError)", nudge: "int already does this. Do not catch it in parse_age."),
        .init(goal: "safe_age never stops the program", test: "return gives('safe_age(\"40\")', 40) and gives('safe_age(\"old\")', None) and gives('safe_age(\"999\")', None)", nudge: "Call parse_age inside try, and return None in the except."),
    ], hints: ["In parse_age, add an if between the two lines that are there.", "`if age < 0 or age > 130:` and then `raise ValueError(\"...\")`.", "In safe_age: `try:`, `return parse_age(text)`, `except ValueError:`, `return None`."]),

    Lesson(id: "json", chapter: "Real programs", title: "Talk in JSON", idea: [
        .text("Programs on different computers send text to each other. **JSON** is the usual form of that text. It looks almost like a dictionary."),
        .text("`import` brings in a tool that comes with Python. `json.loads` turns text into Python values. `json.dumps` turns values into text."),
        .code("import json\n\ntext = '{\"name\": \"Ada\", \"admin\": true}'\nuser = json.loads(text)\nprint(user[\"name\"], user[\"admin\"])\nprint(json.dumps({\"ok\": True, \"error\": None}))", prints: "Ada True\n{\"ok\": true, \"error\": null}"),
        .text("Do you see it? JSON writes `true` and `null`. Python writes `True` and `None`. The tool translates."),
        .text("Bad text raises `json.JSONDecodeError`. Text from outside can always be bad."),
    ], brief: "Write total_price(text). It gets a JSON text such as {\"items\": [{\"price\": 5, \"amount\": 2}]}, and returns a JSON text such as {\"total\": 10}. For text that is not JSON, it returns {\"error\": \"bad json\"} as JSON.",
    starter: "import json\n\n\ndef total_price(text):\n    order = json.loads(text)\n    total = 0\n    # Add price times amount for each item.\n\n    return json.dumps({\"total\": total})\n\n\nprint(total_price('{\"items\": [{\"price\": 5, \"amount\": 2}]}'))\n",
    solution: "import json\n\n\ndef total_price(text):\n    try:\n        order = json.loads(text)\n    except json.JSONDecodeError:\n        return json.dumps({\"error\": \"bad json\"})\n    total = 0\n    for item in order[\"items\"]:\n        total += item[\"price\"] * item[\"amount\"]\n    return json.dumps({\"total\": total})\n\n\nprint(total_price('{\"items\": [{\"price\": 5, \"amount\": 2}]}'))\n",
    checks: [
        .init(goal: "One item", test: "return gives('total_price(\\'{\"items\": [{\"price\": 5, \"amount\": 2}]}\\')', '{\"total\": 10}')", nudge: "order[\"items\"] is a list of dictionaries. Go through it with a loop."),
        .init(goal: "Many items, or none", test: "return gives('total_price(\\'{\"items\": [{\"price\": 5, \"amount\": 2}, {\"price\": 3, \"amount\": 1}]}\\')', '{\"total\": 13}') and gives('total_price(\\'{\"items\": []}\\')', '{\"total\": 0}')", nudge: "Add to total in each round. total += 5 is short for total = total + 5."),
        .init(goal: "Bad text gives an error as JSON", test: "return gives('total_price(\"hello\")', '{\"error\": \"bad json\"}')", nudge: "Put only json.loads into the try."),
    ], hints: ["Start with the loop: `for item in order[\"items\"]:`.", "In the loop: `total += item[\"price\"] * item[\"amount\"]`.", "Around json.loads: `try:` and `except json.JSONDecodeError:`, and there return `json.dumps({\"error\": \"bad json\"})`."]),

    Lesson(id: "classes", chapter: "Real programs", title: "Your own kind of thing", idea: [
        .text("A dictionary accepts any key, so a typo such as `user[\"emial\"]` appears only when the program runs. A **class** describes one kind of thing, with fixed fields."),
        .text("`@dataclass` writes the boring parts for you. After each field you write its type. These **type hints** help your editor to find mistakes. Python itself does not check them."),
        .code("from dataclasses import dataclass\n\n@dataclass\nclass Book:\n    title: str\n    pages: int = 100\n\n    def is_long(self) -> bool:\n        return self.pages > 300\n\nbook = Book(\"Dune\", pages=612)\nprint(book.title, book.is_long())\nprint(Book(\"Notes\"))", prints: "Dune True\nBook(title='Notes', pages=100)"),
        .text("A function in a class is a **method**. `self` is the thing itself: `book.is_long()` looks at the pages of that book. Popular Python web tools, such as FastAPI with Pydantic, build on this style."),
    ], brief: "Write a dataclass Account with owner (a str) and balance (an int, 0 at the start). deposit(amount) adds money. withdraw(amount) takes money away, and raises a ValueError if there is not enough.",
    starter: "from dataclasses import dataclass\n\n\n@dataclass\nclass Account:\n    owner: str\n    # Add balance, deposit and withdraw.\n\n\naccount = Account(\"Ada\")\nprint(account)\n",
    solution: "from dataclasses import dataclass\n\n\n@dataclass\nclass Account:\n    owner: str\n    balance: int = 0\n\n    def deposit(self, amount: int) -> None:\n        self.balance += amount\n\n    def withdraw(self, amount: int) -> None:\n        if amount > self.balance:\n            raise ValueError(\"Not enough money\")\n        self.balance -= amount\n\n\naccount = Account(\"Ada\")\naccount.deposit(50)\nprint(account)\n",
    checks: [
        .init(goal: "A new account has 0", test: "return gives('Account(\"Bo\").balance', 0)", nudge: "A field can have a first value: pages: int = 100."),
        .init(goal: "deposit adds money", test: "a = Account('Bo')\na.deposit(30)\na.deposit(5)\nreturn a.balance == 35", nudge: "Change self.balance, and not only balance."),
        .init(goal: "withdraw takes money away", test: "a = Account('Bo', 50)\na.withdraw(50)\nreturn a.balance == 0", nudge: "It must be possible to take everything."),
        .init(goal: "Too much raises a ValueError, and the money stays", test: "a = Account('Bo', 10)\ntry:\n    a.withdraw(11)\nexcept ValueError:\n    return a.balance == 10\nreturn False", nudge: "Check first, and change the balance after that."),
    ], hints: ["The field is `balance: int = 0`. The methods go below it, with the same indent.", "`def deposit(self, amount: int) -> None:` and in it `self.balance += amount`.", "In withdraw, first `if amount > self.balance: raise ValueError(\"Not enough money\")`, then take it away."]),
]

// MARK: Backend

private let backend: [Lesson] = [
    Lesson(id: "handler", chapter: "Backend", title: "Answer a request", idea: [
        .text("A **backend** is a program that waits for requests and answers them. A browser asks \"GET /users/1\", and the server sends back a status and some data."),
        .text("Below all the tools, it is a function: a request goes in, and a response comes out. We use dictionaries for both."),
        .code("def handle(request):\n    if request[\"path\"] == \"/health\":\n        return {\"status\": 200, \"body\": {\"ok\": True}}\n    return {\"status\": 404, \"body\": {\"error\": \"not found\"}}\n\nprint(handle({\"method\": \"GET\", \"path\": \"/health\"}))", prints: "{'status': 200, 'body': {'ok': True}}"),
        .text("The status tells the caller what happened: 200 is fine, 201 means that something was created, 400 is a bad request, and 404 means that it does not exist."),
        .text("The **method** says what the caller wants. `GET` reads and `POST` creates."),
    ], brief: "Write handle(request) for a list of notes. GET /notes answers 200 with {\"notes\": notes}. POST /notes adds request[\"body\"][\"text\"] to the notes, and answers 201 with {\"text\": ...}. Everything else answers 404 with {\"error\": \"not found\"}.",
    starter: "notes = [\"Buy milk\"]\n\n\ndef handle(request):\n    method = request[\"method\"]\n    path = request[\"path\"]\n    # Your code\n\n    return {\"status\": 404, \"body\": {\"error\": \"not found\"}}\n\n\nprint(handle({\"method\": \"GET\", \"path\": \"/notes\"}))\n",
    solution: "notes = [\"Buy milk\"]\n\n\ndef handle(request):\n    method = request[\"method\"]\n    path = request[\"path\"]\n    if path == \"/notes\" and method == \"GET\":\n        return {\"status\": 200, \"body\": {\"notes\": notes}}\n    if path == \"/notes\" and method == \"POST\":\n        text = request[\"body\"][\"text\"]\n        notes.append(text)\n        return {\"status\": 201, \"body\": {\"text\": text}}\n    return {\"status\": 404, \"body\": {\"error\": \"not found\"}}\n\n\nprint(handle({\"method\": \"GET\", \"path\": \"/notes\"}))\n",
    checks: [
        .init(goal: "GET /notes shows the notes", test: "return gives('handle({\"method\": \"GET\", \"path\": \"/notes\"})', {'status': 200, 'body': {'notes': ['Buy milk']}})", nudge: "Check both the path and the method. and joins two conditions."),
        .init(goal: "POST /notes answers 201", test: "return gives('handle({\"method\": \"POST\", \"path\": \"/notes\", \"body\": {\"text\": \"Walk\"}})', {'status': 201, 'body': {'text': 'Walk'}})", nudge: "The text is two steps deep: request[\"body\"][\"text\"]."),
        .init(goal: "The new note is in the list after that", test: "handle({'method': 'POST', 'path': '/notes', 'body': {'text': 'Walk'}})\nreturn gives('handle({\"method\": \"GET\", \"path\": \"/notes\"})[\"body\"]', {'notes': ['Buy milk', 'Walk']})", nudge: "Append the text to notes before you answer."),
        .init(goal: "Everything else is 404", test: "return gives('handle({\"method\": \"DELETE\", \"path\": \"/notes\"})[\"status\"]', 404) and gives('handle({\"method\": \"GET\", \"path\": \"/x\"})[\"status\"]', 404)", nudge: "Keep the last line of the function."),
    ], hints: ["You need two ifs above the last return.", "The first is `if path == \"/notes\" and method == \"GET\":`.", "For POST: read the text, `notes.append(text)`, and return status 201."]),

    Lesson(id: "validation", chapter: "Backend", title: "Trust nothing", idea: [
        .text("Anybody can send anything to a server. So a backend checks each value before it uses it. This is called **validation**."),
        .text("`isinstance` asks for the kind of a value. A missing key gives `None` with `get`."),
        .code("body = {\"name\": \"Ada\", \"age\": \"36\"}\nprint(isinstance(body.get(\"name\"), str))\nprint(isinstance(body.get(\"age\"), int))\nprint(body.get(\"email\"))", prints: "True\nFalse\nNone"),
        .text("Collect all the problems, and send them together. A caller who gets one error at a time must try again and again."),
        .text("In a real project, a library such as Pydantic does this from your type hints. It is good to know what happens inside."),
    ], brief: "Write validate(body). It returns a list of problems, in this order. If name is not a text, or is empty after strip: \"name is required\". If email is not a text with an @ in it: \"email is not valid\". If password is not a text with at least 8 characters: \"password is too short\".",
    starter: "def validate(body):\n    problems = []\n\n    name = body.get(\"name\")\n    if not isinstance(name, str) or not name.strip():\n        problems.append(\"name is required\")\n\n    # Check email and password.\n\n    return problems\n\n\nprint(validate({\"name\": \"Ada\"}))\n",
    solution: "def validate(body):\n    problems = []\n\n    name = body.get(\"name\")\n    if not isinstance(name, str) or not name.strip():\n        problems.append(\"name is required\")\n\n    email = body.get(\"email\")\n    if not isinstance(email, str) or \"@\" not in email:\n        problems.append(\"email is not valid\")\n\n    password = body.get(\"password\")\n    if not isinstance(password, str) or len(password) < 8:\n        problems.append(\"password is too short\")\n\n    return problems\n\n\nprint(validate({\"name\": \"Ada\"}))\n",
    checks: [
        .init(goal: "Good data has no problems", test: "return gives('validate({\"name\": \"Ada\", \"email\": \"a@b.co\", \"password\": \"12345678\"})', [])", nudge: "8 characters are enough."),
        .init(goal: "An empty body has all three problems", test: "return gives('validate({})', ['name is required', 'email is not valid', 'password is too short'])", nudge: "Keep the order of the task. Do not return after the first problem."),
        .init(goal: "Wrong kinds do not crash it", test: "return gives('validate({\"name\": 5, \"email\": 7, \"password\": 123456789})', ['name is required', 'email is not valid', 'password is too short'])", nudge: "len(123456789) stops the program. Ask isinstance first. or stops at the first True."),
        .init(goal: "An email needs an @", test: "return gives('validate({\"name\": \"Ada\", \"email\": \"ada\", \"password\": \"12345678\"})', ['email is not valid'])", nudge: "\"@\" not in email asks if the sign is missing."),
    ], hints: ["Copy the shape of the check for name.", "For the email: `if not isinstance(email, str) or \"@\" not in email:`.", "For the password: `if not isinstance(password, str) or len(password) < 8:`."]),

    Lesson(id: "sql", chapter: "Backend", title: "Remember it", idea: [
        .text("Variables are gone when a program stops. A **database** keeps the data. You speak to it in **SQL**. SQLite is a small database that comes with Python."),
        .code("import sqlite3\n\ndb = sqlite3.connect(\":memory:\")\ndb.execute(\"CREATE TABLE books (id INTEGER PRIMARY KEY, title TEXT)\")\ndb.execute(\"INSERT INTO books (title) VALUES (?)\", (\"Dune\",))\nprint(db.execute(\"SELECT id, title FROM books\").fetchall())", prints: "[(1, 'Dune')]"),
        .text("`INSERT` adds a row, `SELECT` reads rows, and `WHERE` keeps only some. `fetchall` gives a list, and `fetchone` gives one row or `None`."),
        .text("Look at the `?`. Never put a value into SQL with an f-string. A person could type a piece of SQL as their name, and delete your table. This attack is called **SQL injection**. With `?`, the database treats the value only as data."),
        .text("`(\"Dune\",)` has a comma, because it is a list of values with only one in it. Such a fixed list is called a tuple."),
    ], brief: "Write add_user(db, name), which adds a row and returns its id. cursor.lastrowid has the id. Then write find_user(db, name), which returns {\"id\": ..., \"name\": ...}, or None if there is no such user.",
    starter: "import sqlite3\n\n\ndef connect():\n    db = sqlite3.connect(\":memory:\")\n    db.execute(\"CREATE TABLE users (id INTEGER PRIMARY KEY, name TEXT)\")\n    return db\n\n\ndef add_user(db, name):\n    cursor = db.execute(\"...\")\n    return cursor.lastrowid\n\n\ndef find_user(db, name):\n    pass\n\n\ndb = connect()\n",
    solution: "import sqlite3\n\n\ndef connect():\n    db = sqlite3.connect(\":memory:\")\n    db.execute(\"CREATE TABLE users (id INTEGER PRIMARY KEY, name TEXT)\")\n    return db\n\n\ndef add_user(db, name):\n    cursor = db.execute(\"INSERT INTO users (name) VALUES (?)\", (name,))\n    return cursor.lastrowid\n\n\ndef find_user(db, name):\n    row = db.execute(\"SELECT id, name FROM users WHERE name = ?\", (name,)).fetchone()\n    if row is None:\n        return None\n    return {\"id\": row[0], \"name\": row[1]}\n\n\ndb = connect()\nadd_user(db, \"Ada\")\nprint(find_user(db, \"Ada\"))\n",
    checks: [
        .init(goal: "add_user gives new ids", test: "d = connect()\nreturn add_user(d, 'Ada') == 1 and add_user(d, 'Bo') == 2", nudge: "The SQL is INSERT INTO users (name) VALUES (?), and the second value of execute is (name,)."),
        .init(goal: "find_user finds the row", test: "d = connect()\nadd_user(d, 'Ada')\nadd_user(d, 'Bo')\nreturn find_user(d, 'Bo') == {'id': 2, 'name': 'Bo'}", nudge: "Use SELECT with WHERE name = ?, and fetchone. A row is a tuple, so row[0] is the id."),
        .init(goal: "Nobody gives None", test: "return find_user(connect(), 'Zed') is None", nudge: "fetchone gives None without a row. Check that before you use row[0]."),
        .init(goal: "Dangerous names are only names", test: "d = connect()\nbad = \"x'; DROP TABLE users; --\"\nadd_user(d, bad)\nreturn (find_user(d, bad) or {}).get('name') == bad and find_user(d, \"' OR '1'='1\") is None", nudge: "Use ? in both functions, and no f-string."),
    ], hints: ["Copy the INSERT line of the lesson, and change the table and the column.", "`db.execute(\"SELECT id, name FROM users WHERE name = ?\", (name,)).fetchone()`", "Then `if row is None: return None`, and at the end `return {\"id\": row[0], \"name\": row[1]}`."]),

    Lesson(id: "secrets", chapter: "Backend", title: "Keep a secret", idea: [
        .text("An **API key** is a password for a program. Never write it into the code, because code goes to GitHub, and other people can read it there."),
        .text("Programs read keys and settings from the **environment**: values that the computer gives to a program when it starts. In Python this is `os.environ`, and it works like a dictionary."),
        .code("environ = {\"API_KEY\": \"sk-123456\", \"DEBUG\": \"true\"}\nprint(environ[\"API_KEY\"][:3] + \"...\")\nprint(environ.get(\"DEBUG\") == \"true\")\nprint(int(environ.get(\"PORT\", \"8000\")))", prints: "sk-...\nTrue\n8000"),
        .text("`text[:3]` takes the first three letters, and `text[-4:]` takes the last four. This is a **slice**."),
        .text("All values in the environment are texts, so you must turn them into numbers yourself. If something important is missing, stop at the start with a clear message. This is better than a strange error at night."),
    ], brief: "Write load_settings(environ). It returns a dictionary with key (from API_KEY), port (a number from PORT, or 8000) and debug (True only if DEBUG is the text true). Without an API_KEY it raises a RuntimeError. Then write mask(key), which shows only the last 4 characters: mask(\"sk-123456\") gives \"...3456\".",
    starter: "def load_settings(environ):\n    key = environ.get(\"API_KEY\")\n    # Your code\n\n\ndef mask(key):\n    pass\n\n\nprint(load_settings({\"API_KEY\": \"sk-123456\"}))\n",
    solution: "def load_settings(environ):\n    key = environ.get(\"API_KEY\")\n    if not key:\n        raise RuntimeError(\"API_KEY is missing. Set it before you start the server.\")\n    return {\n        \"key\": key,\n        \"port\": int(environ.get(\"PORT\", \"8000\")),\n        \"debug\": environ.get(\"DEBUG\") == \"true\",\n    }\n\n\ndef mask(key):\n    return \"...\" + key[-4:]\n\n\nsettings = load_settings({\"API_KEY\": \"sk-123456\"})\nprint(mask(settings[\"key\"]))\n",
    checks: [
        .init(goal: "The settings have good first values", test: "return gives('load_settings({\"API_KEY\": \"k\"})', {'key': 'k', 'port': 8000, 'debug': False})", nudge: "Return one dictionary with three keys. The port is a number, and debug is True or False."),
        .init(goal: "It reads PORT and DEBUG", test: "return gives('load_settings({\"API_KEY\": \"k\", \"PORT\": \"9000\", \"DEBUG\": \"true\"})', {'key': 'k', 'port': 9000, 'debug': True}) and gives('load_settings({\"API_KEY\": \"k\", \"DEBUG\": \"false\"})[\"debug\"]', False)", nudge: "The text \"false\" counts as True in Python, because it is not empty. Compare it with \"true\"."),
        .init(goal: "A missing key raises a RuntimeError", test: "return raises('load_settings({})', RuntimeError) and raises('load_settings({\"API_KEY\": \"\"})', RuntimeError)", nudge: "An empty text is also no key. if not key catches both."),
        .init(goal: "mask hides the key", test: "return gives('mask(\"sk-123456\")', '...3456')", nudge: "A slice with a minus counts from the end."),
    ], hints: ["Do the missing key first: `if not key: raise RuntimeError(\"...\")`.", "`int(environ.get(\"PORT\", \"8000\"))` gives the number, and `environ.get(\"DEBUG\") == \"true\"` gives True or False.", "mask is one line: `return \"...\" + key[-4:]`."]),

    Lesson(id: "decorators", chapter: "Backend", title: "The @ sign", idea: [
        .text("In web tools such as FastAPI and Flask you see code like `@app.get(\"/users\")` above a function. The `@` line is a **decorator**. Let us see what it does."),
        .text("In Python, a function is a value, like a number. You can put it into a dictionary, and call it later."),
        .code("def hello():\n    return \"Hi\"\n\nactions = {\"greet\": hello}\nprint(actions[\"greet\"]())", prints: "Hi"),
        .text("A decorator gets the function below it, and can remember it or change it. The one here has a value of its own, so there are two steps: `command(\"greet\")` gives back a function, and that function gets `hello`."),
        .code("commands = {}\n\ndef command(name):\n    def remember(function):\n        commands[name] = function\n        return function\n    return remember\n\n@command(\"greet\")\ndef hello():\n    return \"Hi\"\n\nprint(commands[\"greet\"]())", prints: "Hi"),
        .text("A **tuple** such as `(\"GET\", \"/users\")` can be a key in a dictionary. This is useful for a method and a path together."),
    ], brief: "Build a tiny web framework. route(method, path) is a decorator that stores the function in routes under (method, path). call(method, path) runs the stored function and returns (200, result). For an unknown route it returns (404, \"not found\").",
    starter: "routes = {}\n\n\ndef route(method, path):\n    def remember(function):\n        # Store the function.\n        return function\n    return remember\n\n\ndef call(method, path):\n    pass\n\n\n@route(\"GET\", \"/hello\")\ndef hello():\n    return \"Hello from my own framework\"\n\n\nprint(call(\"GET\", \"/hello\"))\n",
    solution: "routes = {}\n\n\ndef route(method, path):\n    def remember(function):\n        routes[(method, path)] = function\n        return function\n    return remember\n\n\ndef call(method, path):\n    function = routes.get((method, path))\n    if function is None:\n        return (404, \"not found\")\n    return (200, function())\n\n\n@route(\"GET\", \"/hello\")\ndef hello():\n    return \"Hello from my own framework\"\n\n\nprint(call(\"GET\", \"/hello\"))\n",
    checks: [
        .init(goal: "The route is stored", test: "return ('GET', '/hello') in routes", nudge: "Inside remember you know method, path and function."),
        .init(goal: "call runs the function", test: "return gives('call(\"GET\", \"/hello\")', (200, 'Hello from my own framework'))", nudge: "Without parentheses you have the function. With parentheses you run it."),
        .init(goal: "New routes work too", test: "@route('POST', '/hello')\ndef other():\n    return 'made'\nreturn gives('call(\"POST\", \"/hello\")', (200, 'made')) and gives('call(\"GET\", \"/hello\")[0]', 200)", nudge: "The method is a part of the key, so GET and POST on one path are two routes."),
        .init(goal: "Unknown routes give 404", test: "return gives('call(\"GET\", \"/nope\")', (404, 'not found'))", nudge: "routes.get gives None for a key that is missing."),
        .init(goal: "The function still works alone", test: "return gives('hello()', 'Hello from my own framework')", nudge: "remember must return the function."),
    ], hints: ["Storing is one line: a dictionary, a key in square brackets, and the function.", "`routes[(method, path)] = function`", "In call: `function = routes.get((method, path))`. If it is None, return the 404. If not, return `(200, function())`."]),
]

// MARK: Working with AI

private let workingWithAI: [Lesson] = [
    Lesson(id: "messages", chapter: "Working with AI", title: "Talk to a model", idea: [
        .text("A language model is a service on the internet. Your backend sends it a request, as you did in the last chapter. The most important part is a list of **messages**."),
        .code("messages = [\n    {\"role\": \"user\", \"content\": \"Name a color\"},\n    {\"role\": \"assistant\", \"content\": \"Blue\"},\n    {\"role\": \"user\", \"content\": \"Another one\"},\n]\nprint(len(messages), messages[-1][\"content\"])", prints: "3 Another one"),
        .text("`user` is the person and `assistant` is the model. `messages[-1]` is the last one."),
        .text("Here is the surprise: the model remembers nothing between two requests. A chat feels like a memory only because your code sends the whole list each time."),
        .text("In these lessons, a small function plays the model. Real calls need a key and the network. The shape of the code stays the same."),
    ], brief: "Write a class Chat. ask(text) adds a user message, calls model(self.messages), adds the answer as an assistant message, and returns the answer.",
    starter: "def fake_model(messages):\n    # Plays the model. It says how many messages it got.\n    return f\"I see {len(messages)} messages\"\n\n\nclass Chat:\n    def __init__(self, model):\n        # This runs when you write Chat(...).\n        self.model = model\n        self.messages = []\n\n    def ask(self, text):\n        pass\n\n\nchat = Chat(fake_model)\nprint(chat.ask(\"Hello\"))\nprint(chat.ask(\"Do you remember me?\"))\n",
    solution: "def fake_model(messages):\n    # Plays the model. It says how many messages it got.\n    return f\"I see {len(messages)} messages\"\n\n\nclass Chat:\n    def __init__(self, model):\n        # This runs when you write Chat(...).\n        self.model = model\n        self.messages = []\n\n    def ask(self, text):\n        self.messages.append({\"role\": \"user\", \"content\": text})\n        answer = self.model(self.messages)\n        self.messages.append({\"role\": \"assistant\", \"content\": answer})\n        return answer\n\n\nchat = Chat(fake_model)\nprint(chat.ask(\"Hello\"))\nprint(chat.ask(\"Do you remember me?\"))\n",
    checks: [
        .init(goal: "ask returns the answer", test: "return gives('Chat(fake_model).ask(\"Hi\")', 'I see 1 messages')", nudge: "Add the user message before you call the model."),
        .init(goal: "Both messages are stored", test: "c = Chat(lambda messages: 'Yes')\nc.ask('Hi')\nreturn c.messages == [{'role': 'user', 'content': 'Hi'}, {'role': 'assistant', 'content': 'Yes'}]", nudge: "Each message is a dictionary with role and content."),
        .init(goal: "The second question sends the whole chat", test: "c = Chat(fake_model)\nc.ask('One')\nreturn c.ask('Two') == 'I see 3 messages'", nudge: "The model must get question, answer, question. Is the answer in the list?"),
    ], hints: ["There are four steps: add, call, add, return.", "The first is `self.messages.append({\"role\": \"user\", \"content\": text})`.", "Then `answer = self.model(self.messages)`, add it with the role assistant, and return it."]),

    Lesson(id: "structured", chapter: "Working with AI", title: "Get data, not prose", idea: [
        .text("People read prose. Programs need data. So you ask the model to answer in JSON, and you read it with `json.loads`."),
        .text("But a model is not a normal function. It can write a friendly sentence around the JSON, leave out a key, or invent a category. So treat its answer like the input of a stranger: **validate it**."),
        .text("`find` gives the place of the first match, and `rfind` the place of the last one. Both give -1 if there is none. A slice between them cuts out the middle."),
        .code("text = \"Sure! {\\\"mood\\\": \\\"good\\\"} Anything else?\"\nstart = text.find(\"{\")\nend = text.rfind(\"}\")\nprint(text[start:end + 1])", prints: "{\"mood\": \"good\"}"),
        .text("Many AI services can force an answer into a schema. Use that when you can. The check in your code still protects you."),
    ], brief: "Write read_ticket(answer) for a support inbox. Find the JSON in the answer, and return the dictionary. Raise a ValueError if there is no JSON, if category is not in CATEGORIES, or if urgent is not True or False.",
    starter: "import json\n\nCATEGORIES = [\"billing\", \"bug\", \"question\"]\n\n\ndef read_ticket(answer):\n    start = answer.find(\"{\")\n    end = answer.rfind(\"}\")\n    # 1. No JSON? Raise a ValueError.\n    # 2. Read the JSON.\n    # 3. Check category and urgent.\n\n\nprint(read_ticket('Here you go: {\"category\": \"bug\", \"urgent\": true}'))\n",
    solution: "import json\n\nCATEGORIES = [\"billing\", \"bug\", \"question\"]\n\n\ndef read_ticket(answer):\n    start = answer.find(\"{\")\n    end = answer.rfind(\"}\")\n    if start == -1 or end == -1:\n        raise ValueError(\"There is no JSON in the answer\")\n    ticket = json.loads(answer[start:end + 1])\n    if ticket.get(\"category\") not in CATEGORIES:\n        raise ValueError(\"Unknown category\")\n    if not isinstance(ticket.get(\"urgent\"), bool):\n        raise ValueError(\"urgent must be true or false\")\n    return ticket\n\n\nprint(read_ticket('Here you go: {\"category\": \"bug\", \"urgent\": true}'))\n",
    checks: [
        .init(goal: "Clean JSON works", test: "return gives('read_ticket(\\'{\"category\": \"billing\", \"urgent\": false}\\')', {'category': 'billing', 'urgent': False})", nudge: "Cut from start to end + 1, because a slice leaves out its last place."),
        .init(goal: "Talk around the JSON does not matter", test: "return gives('read_ticket(\\'Sure! {\"category\": \"bug\", \"urgent\": true} Good luck.\\')', {'category': 'bug', 'urgent': True})", nudge: "Give only the slice to json.loads."),
        .init(goal: "No JSON raises a ValueError", test: "return raises('read_ticket(\"I cannot do that\")', ValueError)", nudge: "find gives -1 when there is no brace."),
        .init(goal: "An invented category is refused", test: "return raises('read_ticket(\\'{\"category\": \"party\", \"urgent\": true}\\')', ValueError) and raises('read_ticket(\\'{\"urgent\": true}\\')', ValueError)", nudge: "Use get, so a missing key does not raise a KeyError."),
        .init(goal: "urgent must be True or False", test: "return raises('read_ticket(\\'{\"category\": \"bug\", \"urgent\": \"yes\"}\\')', ValueError) and raises('read_ticket(\\'{\"category\": \"bug\"}\\')', ValueError)", nudge: "The type for True and False is bool."),
    ], hints: ["`if start == -1 or end == -1:` and raise. Then read the slice.", "`ticket = json.loads(answer[start:end + 1])`", "`if ticket.get(\"category\") not in CATEGORIES:` and `if not isinstance(ticket.get(\"urgent\"), bool):` are the two checks."]),

    Lesson(id: "retries", chapter: "Working with AI", title: "Try again, politely", idea: [
        .text("AI services are busy. A call can fail with status 429 (too many requests), or with a number of 500 and above (a problem on their side). Often it works a moment later."),
        .text("So you try again, but you wait longer each time: 1 second, 2, 4, 8. This is **exponential backoff**. It gives the service time to recover."),
        .code("for attempt in range(4):\n    print(attempt, 2 ** attempt)", prints: "0 1\n1 2\n2 4\n3 8"),
        .text("`range(4)` counts from 0 to 3, and `2 ** attempt` is 2 to the power of attempt."),
        .text("Do not repeat every error. A status of 400 means that your request is wrong, and it will be wrong again. An exception can carry such a number with it, as `ServiceError` does in the code."),
        .text("`raise` alone, inside an `except`, passes the same problem on."),
    ], brief: "Write call_with_retry(call, wait, attempts=4). It returns call(). If that raises a ServiceError with status 429 or 500 and above, run wait(1), then wait(2), wait(4) and so on, and try again. Raise other errors at once, and raise the last error when no attempts are left. Do not wait after the last one.",
    starter: "class ServiceError(Exception):\n    def __init__(self, status):\n        super().__init__(f\"The service answered {status}\")\n        self.status = status\n\n\ndef call_with_retry(call, wait, attempts=4):\n    for attempt in range(attempts):\n        # Try the call. Decide what to do with a ServiceError.\n        return call()\n",
    solution: "class ServiceError(Exception):\n    def __init__(self, status):\n        super().__init__(f\"The service answered {status}\")\n        self.status = status\n\n\ndef call_with_retry(call, wait, attempts=4):\n    for attempt in range(attempts):\n        try:\n            return call()\n        except ServiceError as error:\n            can_retry = error.status == 429 or error.status >= 500\n            is_last = attempt == attempts - 1\n            if not can_retry or is_last:\n                raise\n            wait(2 ** attempt)\n",
    checks: [
        .init(goal: "A good call needs no wait", test: "waits = []\nreturn call_with_retry(lambda: 'ok', waits.append) == 'ok' and waits == []", nudge: "Return the result of call() at once."),
        .init(goal: "It tries again after 429 and 500", test: "waits, answers = [], [429, 503, 'ok']\ndef call():\n    a = answers.pop(0)\n    if a != 'ok': raise ServiceError(a)\n    return a\nreturn call_with_retry(call, waits.append) == 'ok' and waits == [1, 2]", nudge: "Put return call() into a try, and wait in the except. The waits must be 1 and then 2."),
        .init(goal: "It gives up after the last attempt", test: "waits, count = [], []\ndef call():\n    count.append(1)\n    raise ServiceError(500)\ntry:\n    call_with_retry(call, waits.append)\nexcept ServiceError:\n    return len(count) == 4 and waits == [1, 2, 4]\nreturn False", nudge: "The last attempt has the number attempts - 1. Raise there, and do not wait."),
        .init(goal: "A bad request is not repeated", test: "waits, count = [], []\ndef call():\n    count.append(1)\n    raise ServiceError(400)\ntry:\n    call_with_retry(call, waits.append)\nexcept ServiceError as error:\n    return error.status == 400 and len(count) == 1 and waits == []\nreturn False", nudge: "Look at error.status before you decide to wait."),
    ], hints: ["The shape is `try:`, `return call()`, `except ServiceError as error:`.", "In the except, first decide if you must give up: a status that you do not repeat, or `attempt == attempts - 1`. Then write `raise`.", "If you did not raise, the last line is `wait(2 ** attempt)`. The loop then tries again."]),

    Lesson(id: "tools", chapter: "Working with AI", title: "Give it hands", idea: [
        .text("A model can only write text. With **tools**, it can also ask your code to do something. This is the heart of every AI agent."),
        .text("You tell the model which tools there are. It answers with a wish: the name of a tool, and its input. Your code runs the tool and sends the result back."),
        .code("def add(a, b):\n    return a + b\n\nwish = {\"name\": \"add\", \"input\": {\"a\": 2, \"b\": 3}}\ntools = {\"add\": add}\nprint(tools[wish[\"name\"]](**wish[\"input\"]))", prints: "5"),
        .text("The two stars unpack a dictionary: `add(**{\"a\": 2, \"b\": 3})` is the same as `add(a=2, b=3)`."),
        .text("The model only asks. **Your code decides.** Run only tools from your own list. If a tool fails, send the error back as text, so the model can try something else. For this, `except Exception as error` is fine, because any tool can fail in any way."),
    ], brief: "Write run_tool(call, tools). call has id, name and input. Return {\"tool_use_id\": the id, \"content\": the result as a text, \"is_error\": False}. For an unknown tool, content is \"Unknown tool: NAME\" and is_error is True. If the tool raises, content is the text of the error and is_error is True.",
    starter: "def get_weather(city):\n    if city == \"Atlantis\":\n        raise ValueError(\"No such city\")\n    return f\"Sunny in {city}\"\n\n\nTOOLS = {\"get_weather\": get_weather}\n\n\ndef run_tool(call, tools):\n    pass\n\n\nprint(run_tool({\"id\": \"t1\", \"name\": \"get_weather\", \"input\": {\"city\": \"Oslo\"}}, TOOLS))\n",
    solution: "def get_weather(city):\n    if city == \"Atlantis\":\n        raise ValueError(\"No such city\")\n    return f\"Sunny in {city}\"\n\n\nTOOLS = {\"get_weather\": get_weather}\n\n\ndef run_tool(call, tools):\n    tool = tools.get(call[\"name\"])\n    if tool is None:\n        return {\"tool_use_id\": call[\"id\"], \"content\": f\"Unknown tool: {call['name']}\", \"is_error\": True}\n    try:\n        result = tool(**call[\"input\"])\n    except Exception as error:\n        return {\"tool_use_id\": call[\"id\"], \"content\": str(error), \"is_error\": True}\n    return {\"tool_use_id\": call[\"id\"], \"content\": str(result), \"is_error\": False}\n\n\nprint(run_tool({\"id\": \"t1\", \"name\": \"get_weather\", \"input\": {\"city\": \"Oslo\"}}, TOOLS))\n",
    checks: [
        .init(goal: "It runs the tool", test: "return gives('run_tool({\"id\": \"t1\", \"name\": \"get_weather\", \"input\": {\"city\": \"Oslo\"}}, TOOLS)', {'tool_use_id': 't1', 'content': 'Sunny in Oslo', 'is_error': False})", nudge: "Find the function by its name, and unpack the input with two stars."),
        .init(goal: "The content is always a text", test: "return gives('run_tool({\"id\": \"a\", \"name\": \"add\", \"input\": {\"a\": 2, \"b\": 3}}, {\"add\": lambda a, b: a + b})[\"content\"]', '5')", nudge: "str(5) gives the text \"5\"."),
        .init(goal: "An unknown tool is an error", test: "return gives('run_tool({\"id\": \"x\", \"name\": \"delete_all\", \"input\": {}}, TOOLS)', {'tool_use_id': 'x', 'content': 'Unknown tool: delete_all', 'is_error': True})", nudge: "tools.get gives None for an unknown name."),
        .init(goal: "A tool that fails does not stop the program", test: "return gives('run_tool({\"id\": \"y\", \"name\": \"get_weather\", \"input\": {\"city\": \"Atlantis\"}}, TOOLS)', {'tool_use_id': 'y', 'content': 'No such city', 'is_error': True}) and gives('run_tool({\"id\": \"z\", \"name\": \"get_weather\", \"input\": {\"town\": \"Oslo\"}}, TOOLS)[\"is_error\"]', True)", nudge: "Put only the call of the tool into the try. str(error) is its text."),
    ], hints: ["Start with `tool = tools.get(call[\"name\"])`, and handle None first.", "The call is `tool(**call[\"input\"])`, inside a try.", "There are three returns with the same three keys: unknown tool, failed tool, and success with `str(result)`."]),

    Lesson(id: "async", chapter: "Working with AI", title: "Wait for many at once", idea: [
        .text("A model needs seconds to answer. If you ask it ten things one after the other, you wait ten times. Most of that time, your program does nothing."),
        .text("**async** lets Python do other work while it waits. `async def` makes a function that can wait, and `await` marks the place where it does."),
        .code("import asyncio\n\nasync def ask(question):\n    await asyncio.sleep(0.1)  # Plays the slow network.\n    return question.upper()\n\nasync def main():\n    answers = await asyncio.gather(ask(\"a\"), ask(\"b\"), ask(\"c\"))\n    print(answers)\n\nasyncio.run(main())", prints: "['A', 'B', 'C']"),
        .text("`gather` starts all of them and waits until the last one is done. The answers keep the order of the questions. Here, three waits of 0.1 seconds take 0.1 seconds together."),
        .text("With a list, use one star: `gather(*calls)` unpacks it."),
        .text("A service allows only some calls at the same time. A **semaphore** is a doorman: `async with door:` lets only so many in."),
    ], brief: "Write ask_all(ask, questions, limit). It asks all questions at the same time, but never more than limit at once, and returns the answers in the order of the questions. The function ask is async. Make the doorman with asyncio.Semaphore(limit).",
    starter: "import asyncio\n\n\nasync def ask(question):\n    await asyncio.sleep(0.05)\n    return f\"Answer to {question}\"\n\n\nasync def ask_all(ask, questions, limit):\n    door = asyncio.Semaphore(limit)\n\n    async def one(question):\n        # Go through the door, then ask.\n        pass\n\n    # Start one(...) for each question, and wait for all.\n\n\nprint(asyncio.run(ask_all(ask, [\"a\", \"b\", \"c\"], 2)))\n",
    solution: "import asyncio\n\n\nasync def ask(question):\n    await asyncio.sleep(0.05)\n    return f\"Answer to {question}\"\n\n\nasync def ask_all(ask, questions, limit):\n    door = asyncio.Semaphore(limit)\n\n    async def one(question):\n        async with door:\n            return await ask(question)\n\n    return await asyncio.gather(*[one(question) for question in questions])\n\n\nprint(asyncio.run(ask_all(ask, [\"a\", \"b\", \"c\"], 2)))\n",
    checks: [
        .init(goal: "All answers come back in order", test: "async def f(q):\n    await asyncio.sleep(0.03 if q == 1 else 0.001)\n    return q * 10\nreturn asyncio.run(ask_all(f, [1, 2, 3], 3)) == [10, 20, 30]", nudge: "Return the result of gather, with await before it."),
        .init(goal: "They run at the same time", test: "now, most = [0], [0]\nasync def f(q):\n    now[0] += 1\n    most[0] = max(most[0], now[0])\n    await asyncio.sleep(0.02)\n    now[0] -= 1\nasyncio.run(ask_all(f, list(range(6)), 6))\nreturn most[0] == 6", nudge: "Do not await in a loop, because that is one after the other. Build a list of calls, and give it to gather."),
        .init(goal: "Never more than the limit", test: "now, most = [0], [0]\nasync def f(q):\n    now[0] += 1\n    most[0] = max(most[0], now[0])\n    await asyncio.sleep(0.01)\n    now[0] -= 1\nasyncio.run(ask_all(f, list(range(6)), 2))\nreturn most[0] == 2", nudge: "The await ask(question) must stand inside async with door."),
    ], hints: ["In one: `async with door:` and inside it `return await ask(question)`.", "`[one(question) for question in questions]` makes a list of calls that did not start yet.", "The last line is `return await asyncio.gather(*[one(question) for question in questions])`."]),

    Lesson(id: "context", chapter: "Working with AI", title: "Fit into the window", idea: [
        .text("A model reads **tokens**: small pieces of words. In English, one token is about four letters. You pay for each token, and only so many fit into one request. That limit is the **context window**."),
        .text("A long chat gets too big one day. A simple plan is to keep the newest messages, and drop the oldest."),
        .code("numbers = [1, 2, 3]\nfor number in reversed(numbers):\n    print(number)\nprint(numbers[::-1])", prints: "3\n2\n1\n[3, 2, 1]"),
        .text("`reversed` goes from the end to the start. `break` leaves a loop early. `//` divides and drops the rest, so `7 // 4` is 1."),
        .text("There is one trap. Many services want the first message to come from the user. If your cut leaves an answer at the start, drop it too."),
    ], brief: "Write estimate(text), which returns len(text) // 4 + 1. Then write trim(messages, budget). It keeps the newest messages whose estimates fit into the budget together, in the old order. Stop at the first one that does not fit. After that, drop messages from the start until the first one has the role user.",
    starter: "def estimate(text):\n    pass\n\n\ndef trim(messages, budget):\n    kept = []\n    used = 0\n    for message in reversed(messages):\n        # Does it fit? If not, stop.\n        pass\n    # Bring kept into the old order. Then look at the first role.\n    return kept\n",
    solution: "def estimate(text):\n    return len(text) // 4 + 1\n\n\ndef trim(messages, budget):\n    kept = []\n    used = 0\n    for message in reversed(messages):\n        cost = estimate(message[\"content\"])\n        if used + cost > budget:\n            break\n        kept.append(message)\n        used += cost\n    kept.reverse()\n    while kept and kept[0][\"role\"] != \"user\":\n        kept.pop(0)\n    return kept\n",
    checks: [
        .init(goal: "estimate counts", test: "return gives('estimate(\"\")', 1) and gives('estimate(\"abcdefgh\")', 3)", nudge: "Two slashes divide without a rest."),
        .init(goal: "A short chat stays the same", test: "m = [{'role': 'user', 'content': 'a'}, {'role': 'assistant', 'content': 'b'}, {'role': 'user', 'content': 'c'}]\nreturn trim(m, 100) == m", nudge: "You collect from the end, so the list is backwards. kept.reverse() turns it around."),
        .init(goal: "The oldest messages go first", test: "m = [{'role': 'user', 'content': c * 4} for c in 'abcd']\nreturn [x['content'] for x in trim(m, 4)] == ['cccc', 'dddd']", nudge: "Each of these costs 2, so two of them fit into 4. Exactly full is still fine."),
        .init(goal: "It stops at the first one that does not fit", test: "m = [{'role': 'user', 'content': 'a'}, {'role': 'user', 'content': 'b' * 400}, {'role': 'user', 'content': 'c'}]\nreturn [x['content'] for x in trim(m, 10)] == ['c']", nudge: "Use break. A chat with a hole in the middle confuses the model."),
        .init(goal: "The first message is from the user", test: "m = [{'role': 'user', 'content': 'a'}, {'role': 'assistant', 'content': 'b'}, {'role': 'user', 'content': 'c'}]\nreturn trim(m, 2) == m[2:] and trim(m[:2], 1) == []", nudge: "While the first role is not user, remove the first message. Think of an empty list too."),
    ], hints: ["In the loop: calculate the cost, `break` if `used + cost > budget`, then append and add to used.", "After the loop: `kept.reverse()`.", "At the end: `while kept and kept[0][\"role\"] != \"user\":` and in it `kept.pop(0)`. The word kept alone is False when the list is empty."]),

    Lesson(id: "search", chapter: "Working with AI", title: "Let it look things up", idea: [
        .text("A model does not know your documents. So you find the pieces that fit the question, and put them into the prompt. This is **RAG**: retrieval-augmented generation."),
        .text("How do you find them? An **embedding** turns a text into a list of numbers. Texts with a similar meaning get numbers that point in a similar direction."),
        .text("**Cosine similarity** measures this. It is 1 for the same direction and 0 for nothing in common. Multiply the pairs, add them up, and divide by both lengths. `zip` gives the pairs."),
        .code("import math\n\na, b = [1, 2], [3, 4]\nprint(sum(x * y for x, y in zip(a, b)))\nprint(math.sqrt(sum(x * x for x in b)))", prints: "11\n5.0"),
        .text("`sorted` can sort by anything. `key` is a small function that gives the value to sort by, and `lambda` writes it in one line."),
        .code("docs = [{\"t\": \"a\", \"n\": 2}, {\"t\": \"b\", \"n\": 9}]\nbest = sorted(docs, key=lambda doc: doc[\"n\"], reverse=True)\nprint(best[0][\"t\"])", prints: "b"),
    ], brief: "Write similarity(a, b), the cosine similarity, or 0.0 if one length is 0. Write search(vector, docs, count), which returns the count best docs. Then write build_prompt(question, docs): a line \"Use only these notes:\", one line \"- TEXT\" for each doc, an empty line, and \"Question: QUESTION\".",
    starter: "import math\n\nDOCS = [\n    {\"text\": \"Refunds take 5 days\", \"vector\": [1.0, 0.1]},\n    {\"text\": \"We are open on Sunday\", \"vector\": [0.0, 1.0]},\n    {\"text\": \"Refunds need a receipt\", \"vector\": [0.9, 0.2]},\n]\n\n\ndef similarity(a, b):\n    pass\n\n\ndef search(vector, docs, count):\n    pass\n\n\ndef build_prompt(question, docs):\n    pass\n",
    solution: "import math\n\nDOCS = [\n    {\"text\": \"Refunds take 5 days\", \"vector\": [1.0, 0.1]},\n    {\"text\": \"We are open on Sunday\", \"vector\": [0.0, 1.0]},\n    {\"text\": \"Refunds need a receipt\", \"vector\": [0.9, 0.2]},\n]\n\n\ndef length(vector):\n    return math.sqrt(sum(x * x for x in vector))\n\n\ndef similarity(a, b):\n    size = length(a) * length(b)\n    if size == 0:\n        return 0.0\n    return sum(x * y for x, y in zip(a, b)) / size\n\n\ndef search(vector, docs, count):\n    ranked = sorted(docs, key=lambda doc: similarity(vector, doc[\"vector\"]), reverse=True)\n    return ranked[:count]\n\n\ndef build_prompt(question, docs):\n    notes = \"\\n\".join(f\"- {doc['text']}\" for doc in docs)\n    return f\"Use only these notes:\\n{notes}\\n\\nQuestion: {question}\"\n\n\nprint(build_prompt(\"How long is a refund?\", search([1.0, 0.0], DOCS, 2)))\n",
    checks: [
        .init(goal: "The same direction gives 1, nothing in common gives 0", test: "return abs(similarity([1, 2], [2, 4]) - 1) < 1e-9 and abs(similarity([1, 0], [0, 5])) < 1e-9", nudge: "Divide the sum of the pairs by length of a times length of b."),
        .init(goal: "An empty direction does not crash", test: "return gives('similarity([0, 0], [1, 2])', 0.0)", nudge: "Check for 0 before you divide."),
        .init(goal: "search finds the best notes", test: "return [d['text'] for d in search([1.0, 0.0], DOCS, 2)] == ['Refunds take 5 days', 'Refunds need a receipt'] and len(search([0.0, 1.0], DOCS, 1)) == 1", nudge: "Sort by similarity with reverse=True, and take a slice from the start."),
        .init(goal: "The prompt has the right shape", test: "return gives('build_prompt(\"When?\", DOCS[:2])', 'Use only these notes:\\n- Refunds take 5 days\\n- We are open on Sunday\\n\\nQuestion: When?')", nudge: "The sign \\n is a new line. \"\\n\".join(...) puts it between the notes."),
    ], hints: ["Write a small helper for the length of a vector. The lesson has the formula.", "search: `sorted(docs, key=lambda doc: similarity(vector, doc[\"vector\"]), reverse=True)[:count]`.", "The notes are `\"\\n\".join(f\"- {doc['text']}\" for doc in docs)`. Then one f-string puts everything together."]),
]
