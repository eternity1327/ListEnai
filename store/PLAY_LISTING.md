# Google Play listing

Copy the text below into Play Console. Rules checked on December 24, 2026.

## Before you submit

- [ ] Deploy the server and install the new build. It adds the "Report" button Google requires for AI content, and the notification request.
- [ ] Set `CONTACT_EMAIL` on Render. People who uninstalled the app need it to ask for deletion.
- [ ] Create a Play developer account (one-time US$25).
- [ ] In Google Cloud, set the OAuth consent screen to **In production**. In "Testing", only listed people can sign in.
- [ ] After the first upload, copy the **App signing key** SHA-1 (Play Console, App integrity) into a new Android client in Google Cloud. Without it, Google sign-in fails for everyone who installs from Play.
- [ ] Make a spare Google account for Google's reviewers.
- [ ] Record the microphone video described below.
- [ ] Take at least 2 phone screenshots (4 or more is better).

## Store text

**App name**

```name
ListenAI: Lecture to Lesson
```

**Short description**

```short
Record a Taglish lecture. Get a transcript, lesson, quiz and flashcards.
```

**Full description**

```full
Record your lecture. Review it as a lesson.

ListenAI turns a recording into text, then into a study lesson with a quiz and flashcards. It works with English, Tagalog, and the Taglish we actually use in class.

WHAT YOU CAN DO
• Record a lecture or meeting, even with the screen locked
• Upload an audio file you already have
• Read and correct the transcript
• Make a lesson: Beginner, Detailed, or Exam review
• Take a quiz and retry the questions you missed
• Review key terms with flashcards
• Ask questions about the recording
• Turn a meeting into decisions and action items

NO INTERNET?
Your recording is saved on your phone first. Send it when you are back online, or transcribe it on the phone. Phone transcription needs a one-time 264 MB download and is slower and less accurate. Lessons, quizzes and questions need the internet.

YOUR PRIVACY
• No ads
• When you are signed in, recordings are sent to our server and to Groq, our AI provider, to be turned into text and lessons
• Audio is deleted from our server after it is transcribed
• Report a wrong or offensive AI result inside the app
• Delete one session, or your account and all your online data, inside the app

FOR BETTER RESULTS
Sit close to the speaker. Recordings from the back of a noisy room have more mistakes.

AI can make mistakes. Check important details with your teacher or your book. Ask permission before you record other people.
```

**Category:** Education
**Tags:** choose the closest to notes, study and transcription
**Graphics:** `icon-512.png`, `feature-1024x500.png`
**Privacy policy:** https://listenai-dbif.onrender.com/privacy

## App content answers

| Question | Answer |
|---|---|
| Ads | No |
| Target age | 13 and over |
| Content rating | Utility or education app; no violence, sex, drugs or gambling; users cannot talk to each other |
| Government, finance, health or news app | No |
| Account deletion link | https://listenai-dbif.onrender.com/privacy#delete |

**App access:** choose "All or some functionality is restricted" and add the spare Google account with:

```access
Tap "Sign in with Google" and use the account provided. To try the app without an account, tap "Not now, transcribe on this phone only". Then tap Record or Upload audio, wait for the transcript, and tap Generate to make a lesson. The first request can take about a minute while our server wakes up.
```

## Data safety

- Collects or shares user data: **Yes**
- Encrypted in transit: **Yes**
- Users can request deletion: **Yes**
- Shared: **No** for every row. Render, Supabase and Groq process data for us as service providers. Read their terms once to confirm.

| Data type | Collected | Kept only in memory | Required or optional | Purpose |
|---|---|---|---|---|
| Voice or sound recordings | Yes | No | Optional | App functionality |
| Other user-generated content (titles, transcripts, lessons, questions, reports) | Yes | No | Optional | App functionality |
| User IDs (Google account ID) | Yes | No | Optional | App functionality, account management |
| Name | Yes | Yes | Optional | Account management |
| Email address | Yes | Yes | Optional | Account management |

Name and email are inside Google's sign-in token. The server checks the token and saves only the account ID. "Optional" is correct because the app works on the phone without signing in.

## Foreground service: microphone

**What it is for**

```fgs
ListenAI records lectures and meetings that often last an hour or more. The user taps Record, then Start. The service keeps the recording running when the screen locks or the user opens another app, and a notification shows that ListenAI is recording. The user stops it with "Stop & save".
```

**If it is interrupted**

```impact
The recording would stop partway through a class, and the rest of the lecture would be lost. It cannot be done later because the lecture is happening live.
```

**Video (about 30 seconds):** open ListenAI, tap Record, tap Start, show the timer, wait 15 seconds, pull down the notifications to show "ListenAI is recording your lecture", lock the phone, unlock it, show the timer still running, tap Stop & save. Upload it to YouTube as Unlisted.

## Testing

A new personal developer account needs **12 testers opted in for 14 days in a row** in a closed test before it can publish.

1. **Internal test first:** you and a few friends. Fix what breaks.
2. **Closed test:** invite about 20 people, because some will leave.
3. **Ask for production access** after 14 days.

Groq allows this account 100 requests a day per model, shared by all users. That is about 20 one-hour lectures a day. Raise the limit before a public launch.

Anyone who installed an old ListenAI APK must uninstall it first. Save anything important before uninstalling, because sessions kept on the phone are deleted.

**Post for Facebook and Reddit**

```post
Looking for about 20 students to test ListenAI, an Android app I'm building. It records a lecture, then turns it into a transcript, lesson, quiz and flashcards. It understands Taglish.

What I need: an Android phone, a Google account, and staying in the test for 14 days. Try it on one or two real lectures and tell me what broke.

Good to know: when you sign in, recordings go to my server and an AI service (Groq) to be processed, and the audio is deleted after. Please ask your teacher before you record.

Free, no ads. Comment or message me and I'll send the link.
```

Read each group's rules before posting. Many subreddits limit self-promotion.

**Questions for testers**

1. What phone do you have?
2. How far were you from the speaker?
3. Was the transcript good enough to study from? (1 to 5)
4. Was the lesson correct? What was wrong?
5. Did the app crash, get stuck, or lose a recording?
6. Would you use it again? Why?
