---
type: module
path: "@root/website/src/View/Donation.pudu"
fidelity: Active
tags: [website, view, donation]
aliases: [website View Donation]
---
# Website Donation View

Renders the canonical donation page with a shared page banner, a short explanation, and one explicit PayPal destination.
Support is optional and does not interrupt documentation or search flows. A pudu behind the banner
asks, and perks up when the donate link is hovered or focused ([[website View Pudu]]).

Resolved Grill Log: the view owns presentation only; the external destination is a fixed constant,
not request data, and no payment details are collected by the Pudu website.

## Grill Log

- **Q:** Are payment details collected by the Pudu website? **A:** No; the view presents one fixed external destination and collects no payment details.
- **Q:** Does the donation prompt interrupt documentation or search? **A:** No; support is optional and the prompt appears only behind the banner.

## Referenced by

[[website Site]]
