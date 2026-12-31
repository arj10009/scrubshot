# Can you share a patient screenshot without sharing the patient?

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="figures/banner-dark.svg">
  <img alt="In the made-up example, the screenshot from reception has 6 personal details. The copy you share has 0 of them left, and everything happens on the phone." src="figures/banner-light.svg" width="100%">
</picture>

**ScrubShot hides the names, dates and numbers first, and it all happens on the phone.**

A 44-second demo, with sound (made-up patient):

https://github.com/user-attachments/assets/7d5382f9-5759-49f2-8e09-5a0ae63957ec

*By Arjun Srikanth, GP registrar (family medicine trainee) and mathematician. Built with Claude Code.*

## Why I built it

Doctors send each other screenshots all the time, and so do the tools we use. I'd built [NightDoc](https://github.com/arj10009/nightdoc), an app that reads screenshots of patient bookings with AI. The AI needs to know "72, fever and cough". It doesn't need to know who.

## How it works

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="figures/steps-dark.svg">
  <img alt="Three drawings of the app. 1: a booking message with a name, birthday, Medicare number, address and phone number. 2: the same message with six details covered by black boxes. 3: the covered copy sent in a chat." src="figures/steps-light.svg" width="100%">
</picture>

It reads the picture with the iPhone's own text recognition, then covers the personal details it finds. You check it before you share it: tap a box to show something again, or tap any word to hide it. You can also copy the text, with details swapped for labels like `[name]`.

### What it looks for

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="figures/finds-dark.svg">
  <img alt="What it looks for: names, dates, phone and ID numbers, and home and email addresses." src="figures/finds-light.svg" width="100%">
</picture>

## The hidden part is really gone

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="figures/redraw-dark.svg">
  <img alt="Two ways to hide a name. A black box on top: the text is still there underneath. A new picture, like ScrubShot: the text is gone." src="figures/redraw-light.svg" width="100%">
</picture>

Some tools lay a black box on top, and the text is still there underneath. ScrubShot draws a new picture without it, so nobody can get it back.

> [!IMPORTANT]
> Nothing leaves the phone. The app doesn't use the internet at all.

## How far you can trust it

- It can miss things. Always check the picture before you share it.
- I haven't measured how often it misses, so I can't give you a number yet. That's the next step.
- It looks for Australian formats, such as Medicare numbers.
- So far it has run in Apple's iPhone simulator. It isn't on the App Store.

## Try it

Open `ScrubShot.xcodeproj` in Xcode, run it, and tap "Try it with a made-up message". It needs iOS 17.

## Look closer

- [How it finds personal details](ScrubShot/SensitiveFinder.swift)
- [How it redraws the picture](ScrubShot/Shot.swift)

<sub>SwiftUI, Vision and NaturalLanguage. No third-party packages. The patient in the demo and pictures is made up.</sub>
