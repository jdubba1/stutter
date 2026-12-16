# Stutter

A small macOS menu bar app for practicing spoken English while you work.
Start a session, close the panel, and watch the estimated **um + uh** count in
the menu bar. Try replacing one filler with a quiet pause on your next pass.

## Build and run

Requires macOS 14 or later, Apple Command Line Tools with Swift, and on-device
US English speech recognition for live sessions. No package dependencies or API keys.

```sh
git clone https://github.com/jdubba1/stutter.git
cd stutter
make test
make run
```

The locally signed app lives in `build/Stutter.app`. Look for the waveform
in the menu bar. **Try sample** shows simulated results with the mic off.
Use the sliders button to choose metrics before starting. You can hide the
live number mid-session. The power button quits the app.

**Start session** requests microphone and speech recognition permissions.
If macOS reports that Siri and Dictation are disabled, enable **System Settings →
Keyboard → Dictation**. Siri can stay off. These settings are separate from
microphone and Speech Recognition permissions.

**Stop session** releases the microphone and leaves the summary visible.
Starting another session or sample replaces that summary. There is no history.

## What the numbers mean

- **Fillers** counts recognized um and uh variants. Apple may omit them or
  revise the live transcript. Compare a short scripted sample to your own count
  before relying on these estimates. Enable **Preview recognized words** in the
  sliders menu to inspect the latest words locally. Fillers omitted from the
  transcript cannot be counted. The preview clears when you stop.
- Word totals retain earlier phrases when recognition moves to a later time
  window. Live corrections can still reduce counts. When timestamps are missing,
  a shorter new phrase after a pause is inferred from callback timing.
- **Like** counts every occurrence separately, including “I like it.”
- **Repeats** counts adjacent identical words. **Pauses** counts gaps of at
  least two seconds between recognized segments. Both can be intentional.
- **Pace** estimates words per minute from the first to last timed word after
  five seconds of speech span, including pauses. Timing may settle only at stop.

Stutter listens to the default microphone, including nearby voices. It has no
direct integration with Skydive. Check that both apps hear you before relying
on simultaneous use. If recognition stops, check permissions under System
Settings → Privacy & Security and start a new session.

## Privacy

Stutter requires on-device recognition and never falls back to a cloud service.
It saves only preferences. Audio and recognition results are processed in memory.
Other apps using the microphone have their own privacy settings.

MIT licensed. This is a practice aid, not a clinical assessment.
