---
date: 2026-12-24
category: ecosystem
cover: Ten packages
---

# Ten packages you can use today

Pudu comes with a large standard library, and for many programs it is all you need. Sooner or later, though, a project asks for something more specific. Ten packages are available today, and each one has a page on this site with its documentation, its releases and its source code.

## Building a service

If you are writing a server, you will probably reach for `pudu-lang-httpclient` first. It manages the connections your program opens to other services and keeps them ready to be used again. It works well next to `pudu-lang-resilience`, which decides what to do when one of those services is slow or does not answer. It can try again, wait, or stop asking for a while.

As the program grows, `pudu-lang-mediator` helps you keep its parts from knowing too much about each other, because they exchange requests and notifications instead of calling one another directly. Meanwhile `pudu-lang-log` records what happened in a form you can search later, `pudu-lang-environment` reads your settings and takes care not to print secrets, and `pudu-lang-validator` checks what people send you before you act on it.

## Building an interface

For interfaces there is `pudu-lang-fui`, a collection of components with an unusual idea behind it. When you add a component, its source code is placed in your project, and from then on it belongs to you and you can change it freely. Its natural companion is `pudu-lang-smf`, which keeps track of the state behind a screen and handles forms.

## Writing documentation

The last two are tools. With `pudu-lang-docgen` you can turn a folder of Markdown files into a documentation site. Then there is `pudu-lang-mcp`, which lets other programs ask questions about the language and use the compiler.

We use several of these ourselves. The website you are reading depends on the packages for documentation, logging, messaging, resilience and validation, and running it every day is a good way to find out where they fall short.

## Adding yours

There is no form to fill in. A package is a public repository on GitHub with a `pudu.toml` file and the topic `pudu-package`. Once you publish a release, it will appear among the [packages](/packages) on this site. The chapter about [dependencies](/docs/dependencies) explains how versions work and how a project keeps them fixed.
