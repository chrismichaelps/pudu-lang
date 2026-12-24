---
date: 2026-12-24
category: multiplatform
cover: iOS and Android
---

# Writing one application for two phones

If you have ever built the same screen twice, once for iOS and once for Android, you know how the second one feels. The interesting problems are already solved, and what remains is typing. Pudu lets you write that screen once and have both platforms draw it with their own buttons, their own lists and their own text fields.

There is no web page hidden inside the application. Your code is compiled for the phone, and it asks the system for real views the same way an application written with the platform's own tools would.

## How a screen works

A Pudu application keeps everything it knows in one value called the model. When something happens, such as a tap on a button, the application receives a message. A function you write takes the model and the message and gives back the next model. Another function turns that model into a description of the screen.

You always describe the complete screen, as if you were drawing it from nothing. Pudu compares the new description with the previous one and sends the phone only what changed. A counter that goes from three to four updates one label, and the rest of the screen is left alone.

This has a pleasant consequence for testing. Since an update is an ordinary function, you can check most of your application on your own computer in a moment, without opening a simulator.

## Trying it

The first command creates a project, and the last two open it on each platform.

```sh
pudu init my-app --mobile
cd my-app
pudu test
pudu ios run
pudu android run
```

You will need the developer tools that each platform provides. If you are not sure whether your computer is ready, `pudu ios doctor` and `pudu android doctor` look around and tell you what is missing.

Please keep in mind that the mobile modules are still marked unstable. Their names may change between releases, and your project has to turn them on in its `pudu.toml` file. If you are comfortable with that, the [mobile guide](/docs/mobile) covers the subject from the beginning, and the page about [Pudu across platforms](/multiplatform) can help you decide how much of your application to share.
