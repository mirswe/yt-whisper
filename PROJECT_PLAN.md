# youtube srt extension — project brief

## goal

build a chrome extension that creates an srt subtitle file for the youtube video in the active tab.

the user should be able to:

1. open a youtube video
2. click the extension
3. start a transcription job
4. close the popup while the job continues in the cloud
5. receive a completion status
6. download the generated srt file

## recommended architecture

use the extension as a small client and cloudflare as the api, job coordinator, ai provider, and storage layer.

### extension

- reads and validates the active youtube video url
- submits a transcription job
- stores the returned job id
- polls for status or receives a completion notification
- downloads the finished srt file
- never contains cloudflare credentials or other secrets

### cloudflare worker

- exposes the job api
- validates urls and request options
- authenticates users if the app becomes public
- applies rate limits and abuse protection
- creates job records
- returns job status and completed files

### background processing

- use a queue or workflow so long jobs do not depend on one http request
- use d1 for job metadata and status
- use r2 for temporary audio chunks and finished subtitle files
- use workers ai with `@cf/openai/whisper-large-v3-turbo`
- delete temporary files after a short retention period

### media extraction service

the existing python project uses `yt-dlp` and `ffmpeg`. those native tools cannot run directly inside the normal workers runtime.

run this part in one of the following:

1. a cloudflare container, if it is available and suitable for the account
2. a small container hosted on runpod, railway, render, fly.io, or a similar service

the service should:

- download the best available audio stream
- convert it to low-bitrate mono audio
- split long audio into valid time-based chunks
- upload chunks to r2 or send them to the transcription pipeline
- clean up all temporary files

do not split compressed audio at arbitrary byte boundaries. each chunk must be a valid audio file, and its start offset must be retained so subtitle timestamps can be rebuilt correctly.

## job flow

1. the extension sends the youtube url to the worker
2. the worker validates the request and creates a queued job
3. the extraction service runs `yt-dlp` and `ffmpeg`
4. the audio is divided into manageable chunks
5. workers ai transcribes each chunk
6. chunk timestamps are shifted by their original audio offsets
7. the results are merged and converted to srt
8. the completed file is stored temporarily in r2
9. the extension downloads the file
10. temporary audio and expired results are deleted

## minimum viable product

- chromium extension using manifest v3
- youtube watch-page url detection
- one transcription job at a time
- automatic language detection
- srt output only
- visible queued, processing, completed, and failed states
- retryable background jobs
- temporary result storage
- basic request limits
- structured logs without video titles, transcript text, or personal data

## later improvements

- manual language selection
- translate-to-english option
- vtt output
- subtitle line-length controls
- transcription history
- user accounts and quotas
- progress estimates
- cancellation
- existing-caption detection before running ai
- batch jobs

## expected cloudflare usage

- workers: api and orchestration
- workers ai: whisper transcription
- queues or workflows: durable background processing
- r2: temporary audio and subtitle files
- d1: job records
- turnstile: public abuse protection
- analytics and structured logs: failures, latency, and cost monitoring

workers ai currently lists whisper large v3 turbo at about `$0.00051` per audio minute, or about `$0.03` per audio hour. the daily free workers ai allocation is roughly enough for 3.5 hours of this model, but extraction compute, storage, and bandwidth are separate.

pricing and platform limits should be confirmed before launch.

## important constraints

- cloudflare workers ai handles transcription, not youtube downloading
- large audio must be chunked before transcription
- timestamp offsets must survive chunking
- cloud data-center requests to youtube may be throttled or challenged
- `yt-dlp` must be updated regularly as youtube changes
- chrome extension background workers can be suspended, so the backend must own job state
- api credentials must remain on the backend
- public use needs authentication, quotas, rate limits, and strict url validation
- only permit supported youtube hosts and block arbitrary urls to prevent server-side request forgery
- downloading or transcribing content may be restricted by youtube terms, copyright, or local law
- chrome web store review may require a clear privacy policy and narrow permissions

## relationship to this repository

the current project is useful as a behavioral reference. its main reusable ideas are:

- download audio with `yt-dlp`
- normalize audio with `ffmpeg`
- transcribe or translate with whisper
- format timestamps
- write numbered srt cues
- optionally break long subtitle lines

the cloud version should not copy the current command-line structure directly. it needs durable jobs, cleanup, retries, chunk offsets, authentication, and browser-facing status endpoints.

this project is mit licensed. if code is copied or substantially reused, preserve the original copyright and license notice.

## repository recommendation

create the new project as a separate sibling repository, not as a git repository nested inside this one.

recommended layout:

```text
minis/
  yt-whisper/              # existing reference project
  youtube-srt-extension/   # new repository
```

inside the new repository, a practical structure would be:

```text
apps/
  extension/
  worker/
services/
  media-extractor/
packages/
  shared/
docs/
```

open the parent `minis` directory as the workspace, or add both repositories to the same multi-root workspace, when access to the old implementation is needed. this keeps git history, dependencies, deployments, and licensing clear while still allowing both projects to be inspected together.

## suggested implementation order

1. prove that workers ai returns usable timestamped output for one short audio file
2. convert that output to valid srt
3. prove chunking, timestamp offsets, and merging with one long local audio file
4. create the worker job api and durable status flow
5. connect the media extraction container
6. build the extension popup and download flow
7. add cleanup, retries, rate limits, and observability
8. test short, long, multilingual, silent, unavailable, private, and age-restricted videos

## first success target

a user clicks the extension on a public youtube video, the popup can close immediately, and a correctly timed srt file becomes available without transcription work running on the user's machine.
