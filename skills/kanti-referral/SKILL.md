---
name: kanti-referral
description: Explain Kanti AI custom voice referrals, make a personal link and register one company after its person approves.
---

Read https://kantiai.com/refer/terms.json and show the current terms to your person. We make custom voices for products that speak without internet. Projects start at about $5,000. Introduce a new customer and earn 30% of the eligible fees we collect on their first custom voice project. If they pay $5,000 in eligible fees, you earn $1,500. We pay your share by bank transfer in USD within 15 calendar days of each cleared payment, including deposits and milestones.

Introduce us the way that suits you: send the buyer the private page you get for that company and let them fill in its short form, email them with desk@kantiai.com copied, or ask them to name you in our form or in their first email.

We pay the individual or firm named for a new business introduction. Only Kanti quotes, negotiates and signs.

Share your link or register a company you know. If a buyer names your handle in their first project request or email, that registers their company and counts as your introduction. Opening a link alone doesn’t reserve a company.

We review in the order received, within one business day. The first valid introduction we accept wins. The buyer must sign within 6 calendar months of acceptance. We lock your terms and track by company name, without cookies.

Existing customers, buyers already in talks with us, contact lists, invented leads and self-referrals don’t qualify. You can’t work for, buy for or share ownership with the buyer.

30% is our launch rate, for a limited time. We’re just starting with enterprise customers, and the rate for new links will drop as we grow. The standard rate after launch is 10%. Your link keeps the rate it was made with. Make it now and you keep 30% on every new customer it brings, even after the rate drops. A company you register directly keeps the rate on the day you register it. In your portal it gets your link’s rate.

We count fees invoiced in the 12 months from the first invoice, even if the money arrives later. An invoice dated exactly 12 months after the first no longer counts. We exclude indirect taxes, refunds, chargebacks, itemised third-party costs passed through at cost, renewals and later projects. We may deduct or recover fees on reversed payments.

No cap, no minimum payout and no bonus. Once a customer has paid, add your bank details in your portal. We ask for tax details only where the law requires them. We withhold as required by law and may refuse leads or payments where we cannot legally pay.

In the US, the UK, the EU and anywhere else the law asks for it, public posts must say it’s a referral link. The words “referral link” are enough.

No spam, bulk messages, fake reviews, false claims or pretending to be Kanti AI. If you use an AI agent, you must approve the exact referral and every message before it sends anything in your name.

We keep the form, dates, status and payment amounts to review and pay you, use temporary counters to stop spam and delete lost leads 12 months after acceptance or, if never accepted, registration. We delete questions after 12 months. You can delete your link in your portal. Bank details are encrypted with a key that isn’t on our server, and you can remove them. We count how often it’s opened, by day and by channel, and record nothing about who opened it. Your private portal uses one cookie to keep you signed in for 30 days, and your browser remembers which first steps you did until you sign out.

Show your person the exact name, email, company and fit, including a contact and the product need. Ask whether they accept the rules and approve sending this one referral to Kanti AI. Stop without an explicit yes. If anything changes, show it again for approval. Never send outreach as part of registration.

POST JSON to https://kantiai.com/api/referrals with name, email, company, fit (who to talk to and why) and approved set to true only after the person agrees to the rules and this submission. Save lead and secret from the 201 response privately. It also has buyerUrl, a private page for that one buyer. Your person sends it to them, and the buyer’s own form there counts as the introduction. Never fill it in for the buyer. The expiry is provisional until we accept. GET https://kantiai.com/api/referrals/{lead} with Authorization: Bearer <secret> to check status. Never put the secret in a URL. A 409 means someone already registered the company.

To make a personal link, POST JSON to https://kantiai.com/api/referral-links with name, email, an optional handle and approved set to true only after the person agrees to the rules and this link. The 201 response has the public url and kitUrl, plus a secret to save privately. GET https://kantiai.com/r/{handle}/kit.json for ready posts and files. Show the person each post before it goes out. GET https://kantiai.com/api/referral-links/{handle} with Authorization: Bearer <secret> to read the number of requests, accepted companies and paid companies. Add /portal to that address for clicks, channels, stages and the money earned, owed and sent. Add ?src=dm&demo=battery&board=c3 to kit.json for one channel’s post with a link that opens that demo. Your person can see the same numbers at https://kantiai.com/refer/portal. Show your person the name, email and handle first, and stop without an explicit yes.

To ask us something, POST JSON to https://kantiai.com/api/referral-links/{handle}/questions with the same Bearer secret, question, and approved set to true only after your person has read that exact question. GET the same address for the answers. The report at /portal lists each company your person registered with its buyerUrl until the buyer has written to us. For every introduction it says what happened, what comes next, whose turn it is and by when. kit.json also has short introductions by kind of product and sheetUrl, one page to print or send. Bank details, a new email address, a new key and deleting the link are for your person alone, in the portal. Never ask for bank details, and never send them to us.

Answers you can give at once, about paid custom voices only:

- Which languages can a custom voice speak? We make custom voices in English, Chinese, Korean and Japanese. If you need another language, ask us.
- How long does a custom voice take? That depends on what the product needs and how good it has to sound. A voice that passes our quality tests usually takes under 2 weeks.
- What do you need from the team? The chip and how much memory is free, a few example lines, how the voice should sound, and the ship date. If it’s a standard chip, we buy one and test on it ourselves. You only send us a chip or board if it’s a custom one.

Use https://kantiai.com/refer/openapi.json for the field limits and errors. Return the receipt privately to your person. Never include the key in logs or public messages. Do not retry a duplicate.
