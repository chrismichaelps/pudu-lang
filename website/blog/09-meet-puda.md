---
date: 2026-12-24
category: ecosystem
cover: Meet PUDA
---

# Meet PUDA, machine learning written in Pudu

PUDA is the home of machine learning in Pudu. It is a separate organization with its own library, and that library takes you all the way from multiplying a pair of matrices to asking a trained model for an answer. What makes it unusual is how much of it is written in Pudu itself.

## From numbers to a model

Everything starts with tensors, which are tables of numbers with any number of dimensions. PUDA can do the usual arithmetic with them, and it also keeps track of how each result was obtained. That record is what makes learning possible, because it tells the program how to adjust a model after every mistake.

On top of that you will find the layers that neural networks are made of, the methods that train them, and the tools that prepare text before a model can read it. Training can be stopped and picked up again later from a saved point. When a model is ready, the same library can load it, run it and serve its answers over HTTP. You can also adapt an existing model to a new task without training it again from the beginning.

## The machines it runs on

Calculations run on the processor on macOS, Linux and Windows. If you have a Mac with Apple silicon, they can use its graphics processor as well, and that makes a clear difference with large matrices. When the graphics processor is not available, the library uses the processor instead and your code stays the same.

Graphics cards from NVIDIA are not supported at the moment. The project says so openly in its notes, together with its other limits, and we think that is the right way to present a young library.

## Trying it yourself

You can add the library to a project with one command. It needs Pudu 0.1.5.

```sh
pudu install @pudu-lang-puda/core
```

The [repository](https://github.com/pudu-lang-puda/core) begins with a short example and continues with larger ones, including a program that trains a small language model from nothing. It also explains how its speed was measured, so you can repeat the measurements on your own computer.

PUDA matters to us for another reason. It is one of the largest programs written in Pudu so far, and a project of that size finds the weak points of a language much faster than small examples do.
