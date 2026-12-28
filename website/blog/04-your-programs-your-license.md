---
date: 2026-12-24
category: news
cover: Your program, your terms
---

# The programs you build with Pudu are yours to license

A question comes up with every programming language that is free to use. If I build something with it and sell it, do I owe anybody anything? For Pudu the answer is that your program is yours, and you choose the terms it ships under.

## Where the question comes from

Pudu is published under the Apache License 2.0. It is a friendly license, but like most of them it asks you to keep certain notices when you pass the software along. That is easy to follow when you share the compiler itself. It gets confusing when you compile a program, because a native executable carries a small piece of Pudu inside it. Every program needs that piece to start, to manage memory and to talk to the operating system.

Read strictly, the license could then ask you to attach Pudu's notices to your own application. Nobody wants that, so Pudu's license comes with an exception. When a part of Pudu ends up inside your program because you compiled it, you may distribute that program without carrying the notices along.

## What you can do with it

You can write an application, keep its source private and sell it. You can also publish your work as free software and pick whichever license suits your project. Neither choice requires you to ask for permission.

The compiler and the standard library remain open, and anyone who shares a modified version of them follows the Apache License as usual. The exception is about the programs you make with Pudu, and it does not change the terms of Pudu itself.

This post is a plain explanation and not legal advice. When the details matter to you, please read the [license itself](https://github.com/chrismichaelps/pudu-lang/blob/main/LICENSE), where the exception appears at the end.
