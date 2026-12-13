# License FAQ for Devill's Free Root

Devill's Free Root is licensed under the **GNU General Public License v3**
(GPL-3.0). This is a plain-English guide to the questions people ask most. It
isn't legal advice and it doesn't replace the license. If anything here
disagrees with [LICENSE](LICENSE), the LICENSE wins. If real money or risk is
involved, ask a lawyer.

**The short version:** you can use, study, change and share this software for
any purpose, including commercially, for free. The deal is that if you
**distribute** it, or something built from it, the people you give it to get the
same freedoms, including the source code.

---

## The basics

**Is this open source?**
Yes. The GPL is a free software license approved by both the Free Software
Foundation and the Open Source Initiative.

**Can I use it for free?**
Yes, for any purpose, personal or commercial, with no fee.

**Can I use it at work or in my business?**
Yes. Using it, even to make money, doesn't oblige you to do anything extra. The
GPL's obligations kick in when you *distribute* the software (see below).

**Can I read the code, learn from it and change it?**
Yes, that's the point. You can modify it as much as you like.

**Do I own what I make with it?**
Yes. Files you create *using* the software, like documents or images it
processes, aren't covered by the GPL, unless the software copies its own code
into them.

---

## Selling and distributing

**What counts as "distributing"?**
Giving a copy to someone else: a download, a USB stick, a device with the
software preinstalled, a container image, a copy inside your app. The GPL calls
this "conveying". Running the software yourself isn't distributing, and neither
is letting your own contractors work on it exclusively for you under your
direction.

**Can I sell it?**
Yes. You can charge for copies, for support, for installation, for warranties
or for a service built around it. You can't charge a fee or royalty just for
exercising the rights the GPL gives people, and you can't stop your customers
from sharing it further.

**If I sell a product that includes the software, do I need to ship the source
code too?**
Yes. Whenever you give someone the program, even in compiled form, you must
give them the **complete corresponding source code**, or a way to get it. You
can:

- include the source with the product
- include a written offer, valid for at least 3 years, to give the source to
  anyone who has the product
- for downloads, host the source in the same place as the download

"Complete corresponding source" includes everything needed to build and install
it, like build scripts and instructions, not just the raw code files.

**Do I have to share *my* code too?**
If your code is combined with this software into one program (for example, you
link it in as a library, or you modify it and ship the result), then the whole
combined work must be released under the GPL-3.0 as well, with source. Your
code stays yours, but anyone who receives the combined program gets the GPL
rights over it.

**Can I put it in a closed-source or proprietary product?**
Not as one combined product. You can ship it alongside separate programs that
only talk to it at arm's length (for example, separate executables on the same
disk), which the GPL calls an "aggregate". The line between "combined" and
"separate" can be fuzzy. When in doubt, ask a lawyer or ask me.

**What about devices, like routers or consumer gadgets?**
For consumer products, the GPL-3.0 also requires you to give users the
installation information (such as signing keys) they need to run their own
modified version on the device. It's the "no locking people out" rule.

**Do I have to give the source to the whole world?**
No. You only owe the source to people you distributed the software to. They're
free to share it further.

**What if I only run it on my own server and never give anyone a copy?**
Then you don't have to release anything. The GPL-3.0 has no "network use"
clause, so hosting a service built on it doesn't trigger the source obligation.
(That's what the separate AGPL license is for.)

---

## Modifying and sharing

**Can I modify it and keep my changes private?**
Yes, as long as you don't distribute it. Private changes for your own use
don't have to be shared.

**What must I do when I share a modified version?**

- Keep all copyright, license and warranty notices.
- Mark your changed files with a prominent note saying you changed them and
  when.
- License the whole modified work under the GPL-3.0.
- Provide the source code (see above).

**Can I fork it?**
Yes. Keep the license, the NOTICE file and the copyright notices with your
fork, and follow the rules above.

**Can I combine it with code under another license?**
Often yes, if the other license is GPL-compatible, such as MIT, BSD, Apache-2.0
or LGPL. Code under proprietary licenses, or under GPL-2.0-only, can't be
combined into the same program.

**Can I use the project's name or logo?**
The GPL doesn't give you rights to the project's name or logo. You're free to
say your product is based on it, but please don't imply it's the official
project.

---

## Patents and legal stuff

**Does the GPL cover patents?**
Yes. Everyone who distributes the software grants a patent license for their
contributions, and you can't use patents to stop others from using it.

**What happens if I break the rules?**
Your rights under the license can end. But the GPL-3.0 is forgiving: if you stop
violating the license, your rights come back, and if this is your first
violation and you fix it within 30 days of being told, they're reinstated for
good.

**There's a warranty, right?**
No. The software is provided as is, with no warranty. See the license for
details.

---

## Questions specific to Devill's Free Root

**Can I run it on my VPS or server?**
Yes, for any purpose. Running it yourself isn't distributing it, so you don't
owe anyone anything.

**Can I offer shells or "rooted" environments to customers using it?**
The GPL doesn't stop you. Hosting a service you run yourself doesn't trigger the
source obligation, because the GPL-3.0 has no network clause. Please follow the
terms of the underlying Ubuntu, Debian or Alpine images too.

**Can I include the scripts in my own tool, image or product?**
Yes, under the GPL: if you hand it to other people, they get the source and
the same freedoms, and the combined work is GPL-3.0 too.

**What about proot and the root filesystems?**
They're separate programs under their own licenses (proot is GPL-2.0, and each
package in the Ubuntu, Debian and Alpine images has its own). They aren't
re-licensed by this project. See [NOTICE](NOTICE).

**I want to use proot's source too.**
Grab it from [proot-me/proot](https://github.com/proot-me/proot).

---

## Contributing and other licenses

**Can I contribute?**
Please do. See [CONTRIBUTING.md](CONTRIBUTING.md) for the terms contributions
come under.

**Can I get a different license, for example to avoid sharing source?**
Possibly. The copyright holder may be able to offer separate terms. See
[ALTERNATIVE-LICENSING.md](ALTERNATIVE-LICENSING.md). You never need this just
to use the software commercially, only if you can't or don't want to follow the
GPL's sharing rules.

**I think someone is breaking the license.**
Please write to https://github.com/DevillNotDevil/freeroot/issues.
