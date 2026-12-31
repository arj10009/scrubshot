# Can you share a patient screenshot without sharing the patient?

**ScrubShot hides the names, dates and numbers first, and it all happens on the phone.**

A 44-second demo, with sound (made-up patient):



https://github.com/user-attachments/assets/7d5382f9-5759-49f2-8e09-5a0ae63957ec



*By Arjun Srikanth, GP registrar (family medicine trainee) and mathematician. Built with Claude Code.*

## Why I built it

Doctors send each other screenshots all the time, and so do the tools we use. I'd built [NightDoc](https://github.com/arj10009/nightdoc), an app that reads screenshots of patient bookings with AI. The AI needs to know "72, fever and cough". It doesn't need to know who.

## How it works

1. **It reads the picture** using the iPhone's own text recognition.
2. **It finds the personal details:** names, dates, phone numbers, emails, addresses and ID numbers like Medicare, even when they run onto a second line.
3. **You check it.** Tap a box to show something again, or tap any word to hide it.
4. **It draws a new picture.** What was under a box isn't in the new image at all, so nobody can recover it.

You can also copy the text, with details swapped for labels like `[name]`.

## Three choices that matter

- **Nothing leaves the phone.** The app doesn't use the internet at all.
- **The boxes are permanent.** Some tools lay a black box on top, and the text is still there underneath. This redraws the image without it.
- **The person has the last word.** Automatic detection makes mistakes, so checking is part of the design.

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

<sub>SwiftUI, Vision and NaturalLanguage. No third-party packages. The sample patient is made up.</sub>
