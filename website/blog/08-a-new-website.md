---
date: 2026-12-24
category: news
cover: A new website
---

# Pudu has a new website

If you have visited us before, you will have noticed that things look different. We rebuilt the Pudu website from the beginning. The old one had grown page by page, and it had become harder than it should be to find an answer in it.

## What we changed

Reading the [documentation](/docs) should feel calmer now. The chapters stay on one side while you read, and the sections of the current page stay on the other, so you always know where you are. The [reference for the standard library](/modules) can be searched by name, and also by the shape of what you need. If you know that you have a list and want a number, you can search for exactly that.

Packages have a proper home as well. Each one has [its own page](/packages) with its documentation, its releases and its source, and you can read all of it without leaving the site. If you only want to see what the language looks like, the [playground](/playground) runs a program for you with nothing to install.

This blog is new too. We will use it for releases and for longer explanations that do not fit in the documentation.

## Built with Pudu

The website is a Pudu program. Its pages are ordinary values in the language, and almost all of them are prepared once when the site is published. The few that depend on something outside, like the package pages, are made at the moment you ask for them.

The posts themselves are plain Markdown files that live in the same repository as the language. We do not keep a database, and correcting a typo is as simple as proposing a change to a file. You will find a link for that at the end of every post.

There are surely things we missed. If a page is broken or you cannot find what you came for, please [open an issue](https://github.com/chrismichaelps/pudu-lang/issues) and tell us about it.
