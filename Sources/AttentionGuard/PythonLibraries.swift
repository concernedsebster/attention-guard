extension PythonRunner {
    /// Small stand-ins for `fastapi` and `pydantic`, with the same names. So the lessons use the real syntax without an installation.
    /// They know only what the lessons use.
    static let libraries = #"""
import asyncio, inspect, json, re, sys, types, typing
from urllib.parse import parse_qs, urlsplit, urlencode

class ValidationError(ValueError): pass
MISSING = object()

def convert(kind, value, name):
    origin, parts = typing.get_origin(kind), typing.get_args(kind)
    if kind in (inspect.Parameter.empty, typing.Any): return value
    if origin is typing.Union:
        if value is None and type(None) in parts: return None
        for part in parts:
            if part is type(None): continue
            try: return convert(part, value, name)
            except ValidationError as error: problem = error
        raise problem
    if origin is list or kind is list:
        if not isinstance(value, list): raise ValidationError(name + ": Input should be a valid list")
        return [convert(parts[0], item, name) for item in value] if parts else value
    if origin is dict or kind is dict:
        if not isinstance(value, dict): raise ValidationError(name + ": Input should be a valid dictionary")
        return value
    if isinstance(kind, type) and issubclass(kind, BaseModel):
        if isinstance(value, kind): return value
        if not isinstance(value, dict): raise ValidationError(name + ": Input should be a valid dictionary")
        return kind(**value)
    if kind is bool:
        if isinstance(value, bool): return value
        if str(value).lower() in ("true", "1"): return True
        if str(value).lower() in ("false", "0"): return False
        raise ValidationError(name + ": Input should be a valid boolean")
    if kind in (int, float):
        try:
            if isinstance(value, bool) or not isinstance(value, (int, float, str)): raise ValueError
            if kind is int and isinstance(value, float) and value != int(value): raise ValueError
            return kind(value)
        except ValueError: raise ValidationError(name + ": Input should be a valid " + ("integer" if kind is int else "number")) from None
    if kind is str:
        if isinstance(value, str): return value
        raise ValidationError(name + ": Input should be a valid string")
    return value

class FieldInfo:
    def __init__(self, default=MISSING, *, gt=None, ge=None, lt=None, le=None, min_length=None, max_length=None):
        self.default = MISSING if default is ... else default
        self.rules = [(gt, lambda v, r: v > r, "greater than"), (ge, lambda v, r: v >= r, "at least"), (lt, lambda v, r: v < r, "less than"),
                      (le, lambda v, r: v <= r, "at most"), (min_length, lambda v, r: len(v) >= r, "at least this long:"), (max_length, lambda v, r: len(v) <= r, "at most this long:")]
    def check(self, value, name):
        for rule, test, words in self.rules:
            if rule is not None and value is not None and not test(value, rule): raise ValidationError("%s: Input should be %s %s" % (name, words, rule))
        return value

def Field(default=MISSING, **rules): return FieldInfo(default, **rules)

def plain(value):
    if isinstance(value, BaseModel): return value.model_dump()
    if isinstance(value, dict): return {key: plain(item) for key, item in value.items()}
    if isinstance(value, (list, tuple, set)): return [plain(item) for item in value]
    return value

class BaseModel:
    def __init__(self, **data):
        problems = []
        for name, kind in typing.get_type_hints(type(self)).items():
            default = getattr(type(self), name, MISSING)
            info = default if isinstance(default, FieldInfo) else FieldInfo(default)
            if name not in data:
                if info.default is MISSING: problems.append(name + ": Field required")
                else: setattr(self, name, json.loads(json.dumps(info.default)) if isinstance(info.default, (list, dict)) else info.default)
                continue
            try: setattr(self, name, info.check(convert(kind, data[name], name), name))
            except ValidationError as error: problems.append(str(error))
        if problems: raise ValidationError("\n".join(problems))
    def model_dump(self, exclude_unset=False): return {name: plain(getattr(self, name)) for name in typing.get_type_hints(type(self))}
    def __eq__(self, other): return type(self) is type(other) and self.model_dump() == other.model_dump()
    def __repr__(self): return type(self).__name__ + "(" + ", ".join("%s=%r" % (n, getattr(self, n)) for n in typing.get_type_hints(type(self))) + ")"

class HTTPException(Exception):
    def __init__(self, status_code, detail=None):
        super().__init__(detail)
        self.status_code, self.detail = status_code, detail

class Depends:
    def __init__(self, dependency): self.dependency = dependency

class Header(FieldInfo): pass
class Query(FieldInfo): pass

class APIRouter:
    def __init__(self, prefix="", dependencies=(), **_): self.prefix, self.routes, self.dependencies = prefix, [], list(dependencies)
    def add(self, method, path, status_code=200, response_model=None, **_):
        def remember(function):
            self.routes.append((method, self.prefix + path, function, status_code, response_model, self.dependencies))
            return function
        return remember
    def get(self, path, **options): return self.add("GET", path, **options)
    def post(self, path, **options): return self.add("POST", path, **options)
    def put(self, path, **options): return self.add("PUT", path, **options)
    def patch(self, path, **options): return self.add("PATCH", path, **options)
    def delete(self, path, **options): return self.add("DELETE", path, **options)
    def include_router(self, router, prefix=""):
        self.routes += [(m, self.prefix + prefix + p, f, s, r, self.dependencies + d) for m, p, f, s, r, d in router.routes]

class FastAPI(APIRouter):
    def __init__(self, **_):
        super().__init__()
        self.dependency_overrides = {}

def finish(value): return asyncio.run(value) if inspect.iscoroutine(value) else value

def call(app, function, path, query, headers, body, cache):
    values, problems, hints = {}, [], typing.get_type_hints(function)
    for name, parameter in inspect.signature(function).parameters.items():
        kind, default = hints.get(name, inspect.Parameter.empty), parameter.default
        if isinstance(default, Depends):
            needed = app.dependency_overrides.get(default.dependency, default.dependency)
            if needed not in cache: cache[needed] = call(app, needed, path, query, headers, body, cache)
            values[name] = cache[needed]
            continue
        info = default if isinstance(default, FieldInfo) else FieldInfo(MISSING if default is inspect.Parameter.empty else default)
        try:
            if name in path: values[name] = info.check(convert(kind, path[name], name), name)
            elif isinstance(kind, type) and issubclass(kind, BaseModel):
                if body is None: raise ValidationError("body: Field required")
                values[name] = convert(kind, body, "body")
            else:
                source, key = (headers, name.replace("_", "-").lower()) if isinstance(default, Header) else (query, name)
                if key in source: values[name] = info.check(convert(kind, source[key], name), name)
                elif info.default is MISSING: raise ValidationError(name + ": Field required")
                else: values[name] = info.default
        except ValidationError as error: problems += str(error).split("\n")
    if problems: raise HTTPException(422, problems)
    return finish(function(**values))

def shape(model, value):
    if model is None: return plain(value)
    if typing.get_origin(model) is list: return [shape(typing.get_args(model)[0], item) for item in value]
    return model(**plain(value)).model_dump()

class Response:
    def __init__(self, status_code, data): self.status_code, self.text = status_code, "" if status_code == 204 else json.dumps(data)
    def json(self): return json.loads(self.text)

class TestClient:
    __test__ = False
    def __init__(self, app): self.app = app
    def request(self, method, url, json=None, headers=None, params=None):
        parts = urlsplit(url)
        query = {name: found[-1] for name, found in parse_qs(parts.query + "&" + urlencode(params or {}), keep_blank_values=True).items()}
        headers, known = {name.lower(): value for name, value in (headers or {}).items()}, False
        for wanted, pattern, function, status, model, needed in self.app.routes:
            match = re.fullmatch(re.sub(r"\{(\w+)\}", r"(?P<\1>[^/]+)", pattern), parts.path)
            if not match: continue
            known = True
            if wanted != method: continue
            try:
                cache = {}
                for item in needed: call(self.app, self.app.dependency_overrides.get(item.dependency, item.dependency), match.groupdict(), query, headers, json, cache)
                return Response(status, shape(model, call(self.app, function, match.groupdict(), query, headers, json, cache)))
            except HTTPException as error: return Response(error.status_code, {"detail": error.detail})
        return Response(405, {"detail": "Method Not Allowed"}) if known else Response(404, {"detail": "Not Found"})
    def get(self, url, **options): return self.request("GET", url, **options)
    def post(self, url, **options): return self.request("POST", url, **options)
    def put(self, url, **options): return self.request("PUT", url, **options)
    def patch(self, url, **options): return self.request("PATCH", url, **options)
    def delete(self, url, **options): return self.request("DELETE", url, **options)

for name, things in {"pydantic": [BaseModel, Field, ValidationError], "fastapi": [FastAPI, APIRouter, HTTPException, Depends, Header, Query], "fastapi.testclient": [TestClient]}.items():
    module = types.ModuleType(name)
    for thing in things: setattr(module, thing.__name__, thing)
    sys.modules[name] = module
sys.modules["fastapi"].testclient = sys.modules["fastapi.testclient"]
"""#
}
