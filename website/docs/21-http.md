# HTTP servers and clients

`Std.Http.Server` answers HTTP requests and `Std.Http.Client` makes them. A server is built from values — routes, a router, handlers — so most of it can be written and tested without opening a socket.

## Handlers and routes

A handler is a function from a request to a response. A route pairs a method and a path pattern with a handler, and a router holds the routes:

```pudu
module Greeter

import Std.Http as Http
import Std.Http.Server.Reply as Reply
import Std.Http.Server.Route as Route
import Std.Option as Option

/// Greets the name in the query, or the world.
fn hello(request: Route.Request) -> Http.Response {
  let name = Option.unwrapOr(Route.queryParam(&request, "name"), "world")
  Reply.text(200, "Hello, {name}!")
}

/// Names the user whose id the path carries.
fn user(request: Route.Request) -> Http.Response {
  match Route.param(&request, "id") {
    case Some(id) => Reply.text(200, "user {id}")
    case None => Reply.text(400, "no user")
  }
}

/// A GET request for a target, as the server would hand it to the router.
fn requestFor(target: Str) -> Route.Request {
  Route.Request{
    message: Http.Request{method: Http.Get, target: target, headers: [], body: "", binaryBody: None},
    path: Route.pathOf(target),
    params: mapOf([]),
    query: Route.queryOf(target),
    peer: "example",
    arriving: None,
  }
}

fn main() {
  let router = Route.routing(&[Route.get("/hello", hello), Route.get("/users/:id", user)])
  for target in ["/hello?name=Ada", "/hello", "/users/7", "/nowhere"] {
    let response = Route.dispatch(&router, requestFor(target))
    print("GET {target} -> {response.status.code} {response.body}")
  }
}
```

```output
GET /hello?name=Ada -> 200 Hello, Ada!
GET /hello -> 200 Hello, world!
GET /users/7 -> 200 user 7
GET /nowhere -> 404 no route for /nowhere
```

`:id` in a pattern captures one piece of the path, read with `Route.param`. `Route.queryParam` reads the query string. A request nothing matches is answered `404`.

Because a router is a value and `Route.dispatch` is a function, the `ask` helper above is all a test needs: no port, no network, and no waiting.

## Replies

`Std.Http.Server.Reply` builds the common responses:

| Reply | Answers |
| --- | --- |
| `Reply.text(status, text)` | plain text |
| `Reply.html(status, html)` | an HTML page from text |
| `Reply.page(status, document)` | a page built with `Std.Html`, escaped by construction |
| `Reply.json(status, encoded)` | JSON that is already text |
| `Reply.jsonValue(status, value)` | a `Std.Json` value, encoded |
| `Reply.empty(status)` | a status and nothing else |
| `Reply.unprocessable(reason)` | `422`, for a body that could not be acted on |

## A JSON API

A handler reads the body with `Route.body`, decodes it, and answers:

```pudu
module Api

import Std.Http as Http
import Std.Http.Server.Reply as Reply
import Std.Http.Server.Route as Route
import Std.Json as Json
import Std.Option as Option

/// Creates a task from a JSON body with a non-empty "title".
fn create(request: Route.Request) -> Http.Response {
  let value = match Json.decode(Route.body(&request)) {
    case Ok(held) => held
    case Err(_) => { return Reply.text(400, "the body is not JSON") }
  }
  let title = match Json.field(&value, "title") {
    case Some(field) => Json.asText(&field)
    case None => None
  }
  match title {
    case Some(text) if !text.trim().isEmpty() =>
      Reply.jsonValue(201, Json.object(&[("title", Json.Text(text)), ("done", Json.Boolean(false))]))
    case _ => Reply.unprocessable("title must be non-empty text")
  }
}

/// A POST to /tasks carrying a body.
fn postRequest(body: Str) -> Route.Request {
  Route.Request{
    message: Http.Request{method: Http.Post, target: "/tasks", headers: [], body: body, binaryBody: None},
    path: "/tasks",
    params: mapOf([]),
    query: mapOf([]),
    peer: "example",
    arriving: None,
  }
}

fn main() {
  let router = Route.routing(&[Route.post("/tasks", create)])
  for body in ["\{\"title\": \"write the docs\"\}", "\{\"title\": \"\"\}", "not json"] {
    let response = Route.dispatch(&router, postRequest(body))
    print("POST {body} -> {response.status.code}")
  }
}
```

```output
POST {"title": "write the docs"} -> 201
POST {"title": ""} -> 422
POST not json -> 400
```

## Serving

`Std.Http.Server` turns a router into a server and listens. `listenAndServe` takes the host, the port, and how many connections to serve before stopping, where `0` means no limit:

```pudu
module Serve

import Std.Env as Env
import Std.Http as Http
import Std.Http.Server as Server
import Std.Http.Server.Reply as Reply
import Std.Http.Server.Route as Route

/// The only page this server has.
fn home(_request: Route.Request) -> Http.Response {
  Reply.text(200, "Served by Pudu")
}

fn main() {
  let server = Server.server(&Route.routing(&[Route.get("/", home)]))
  if Env.hasFlag("--serve") {
    match Server.listenAndServe(&server, "127.0.0.1", 8080, 0) {
      case Ok(_) => print("stopped")
      case Err(problem) => print("could not serve: {problem}")
    }
  } else {
    print("run with --serve to listen on http://127.0.0.1:8080")
  }
}
```

```output
run with --serve to listen on http://127.0.0.1:8080
```

The server reads requests with limits on their size and on how long they may take, runs a fixed pool of workers, and stops cleanly when the program is asked to stop. [Std.App](/module/Std.App) builds on it with configuration, health checks, and graceful shutdown for a complete service.

## Making requests

`Std.Http.Client` fetches a URL within limits on size, time, and redirects. Verified TLS is used for `https`:

```pudu
module Fetch

import Std.Env as Env
import Std.Http.Client as Client

fn main() {
  if Env.hasFlag("--fetch") {
    match Client.fetch("https://example.com", &Client.limits()) {
      case Ok(response) => print("status {response.status.code}, {response.body.length()} characters")
      case Err(problem) => print(Client.explain(&problem))
    }
  } else {
    print("run with --fetch to request https://example.com")
  }
}
```

```output
run with --fetch to request https://example.com
```

A failed request is a value: the network being down, a timeout, and a response larger than the limit each arrive as a `ClientError` the program decides what to do with.
