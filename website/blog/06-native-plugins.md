---
date: 2026-12-24
category: multiplatform
cover: Native plugins
---

# Reaching the parts of a phone that Pudu does not cover

The standard library handles a good share of what a mobile application does, but no library can cover everything. Perhaps your company has a camera component it has used for years, or you need a sensor that only a few devices have. For those moments Pudu has native plugins.

A plugin is a package. It contains source code written for iOS and for Android, and a small Pudu module that stands in front of both. The application imports that module and calls it like any other, and it does not need to know which platform answers.

## Creating a plugin

One command prepares the whole package, including its tests and a folder for each platform.

```sh
pudu plugin init pudu-biometrics
```

From there you fill in the native side with the language each platform expects, and you describe the package in its `pudu.toml` file. That description says which system libraries the plugin needs, which permissions it asks for and which files belong to each platform.

## What happens when you build

When you build an application, Pudu looks at which plugins it really imports. A plugin that sits in your dependencies without being used is left out of the result. The ones you do use are compiled and linked, and their permissions and settings are added to the application for you. The compiled pieces are kept, so the following build has less to do.

## Talking to it

Calling a plugin works a lot like sending a letter. Your application makes the request, carries on, and receives the answer later as a message. A plugin can also speak first, which is how things like push notifications arrive. And if it has something to show, such as a camera preview, you can place its view on the screen among the views written in Pudu.

The [guide to native plugins](/docs/native-plugins) explains every setting and shows the code for both platforms. If you publish a plugin that others could use, we would be happy to hear about it.
