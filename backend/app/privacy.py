from html import escape

from app import config

CONTACT = f"Email {escape(config.CONTACT_EMAIL)}." if config.CONTACT_EMAIL else "Use the developer email on our Google Play page."

PRIVACY = f"""<!doctype html>
<html lang="en">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width">
<title>ListenAI Privacy Policy</title>
<style>body {{ font: 16px/1.6 system-ui, sans-serif; max-width: 42rem; margin: 2rem auto; padding: 0 1rem; }}</style>
<h1>ListenAI Privacy Policy</h1>
<p>Last updated December 24, 2026</p>
<h2>What we collect</h2>
<ul>
<li><b>Google account ID</b>, to keep your sessions private to you. We do not store your name, email, or photo.</li>
<li><b>Recordings</b> you choose to transcribe online. They are deleted from our server after transcription.
If transcription fails, the recording may stay until you retry or delete the session.</li>
<li><b>Titles, transcripts, lessons, and questions</b>, stored until you delete them.</li>
<li><b>Reports</b> you send about AI content, with the reported text. We read them to fix problems.
They are deleted with the session.</li>
</ul>
<p>Transcribing on the phone sends nothing to us. The phone downloads its speech model once from Hugging Face.</p>
<h2>Who processes it</h2>
<p>Render runs our server, Supabase stores our database, Groq turns speech into text and writes the lessons,
and Google handles sign-in. We do not sell your data or show ads.</p>
<h2>Recording other people</h2>
<p>Ask your teacher or meeting members for permission before you record them.</p>
<p>ListenAI is not for children under 13.</p>
<h2 id="delete">Delete your data</h2>
<p>Delete one session with the trash icon. To delete everything, open the app, tap the account icon, then
<b>Delete my account and data</b>. This removes all your online sessions at once.</p>
<p>No longer have the app? {CONTACT}</p>
<h2>Contact</h2>
<p>{CONTACT}</p>
</html>
"""
