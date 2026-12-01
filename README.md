# sbrfixscript
A basic windows batch script with ffmpeg to replace the Steel ball run ending with an alternative

Steel Ball Run is great, but the ending song of the first season isn't so great. I knew that I wouldn't want to hear that song in the context of the show, so I took it up as a small challenge.

This is essentially my first script (might be a bit excessive to even call it a script) and my first attempt at using detailed ffmpeg arguments, which took a long time to look up. Basically, expect this to be not so high quality, but hopefully functional for if someone wants it. Feedback would be appreciated as long as it is constructive.

**Requirements**
- A computer (that runs windows)
- Windows 10 maybe? Should work on 11 but I haven't tested
- FFMPEG (naturally)
- A legally obtained copy of a Steel Ball Run Episode (or hell, any other show that you need to replace the video and audio of a 90 second section and have a legally obtained copy of, could be useful for other things)
- A replacement video file that gets renamed to "splice.webm" (I ripped my replacement from youtube with yt-dlp [https://youtube.com/watch?v=5W1m6BqvQu4]), that is 90 seconds long. If it is longer, I have no idea what the script will do (probably explode)

Here are the basic mechanics if you are interested:

For my own personal use, it can skip steps 1 and 2, but for anyone else to use it I had to add them.
1. Request the drive where the file path is (yes I know I could've bundled those two steps together but I cannot be asked)
2. Request the directory with the file
3. Request the original file name (Must include the file extension)
  3.1. Sets file name and extension based on input
4. Request the audio track number (you might be able to tell i was frustrated with ffmpeg at this point; the script only alters one audio track meaning you can listen to the original audio on any other track, if present)
  4.1. Counts the tracks
  4.2. Redundant skip audio (why I added this is a mystery even to me now)
5. Set the splice starting time (formatted as stated, you have leeway of about a second, 0.5s on either side of the perfect alignment. I use audacity because I'm particular but you can eyeball based on the timestamp on file)
  5.1 Calculates all the numbers needed to be used as variables for the ffmpeg command
  5.2 Verifies that the time is valid (idk bro I just be putting stuff in here)
6. Lists variables (this was more for my own testing purposes and also to display the SKIP_AUDIO flag if it got triggered)
  6.1 Figures out what filter should be used based on the SKIP_AUDIO flag
  6.2 Yet more confirmation that the track count is correct because of course it needs that (it probably doesnt and I'm just stupid)
  6.3 Sets basic metadata including that it defaults to language=jpn, because I listen in sub. If you want it changed its a 3 letter fix
7. Runs the first ffmpeg script, pass 1 (I won't rehash what everything does, if you really want to know you can look it up, but I'll give a brief summary)
   7.1 The script, for both passes, essentially 
     - Mutes a 90 second segment of the selected audio track starting at the provided timestamp
     - Replaces the original video with whatever file is called "splice.webm" starting at the same timestamp, limited to the same duration (more on that in the required section)
     - Sets the bitrate to be constant (I could not get VBR to work no matter what I tried, so it just defaults to 5000 kb/s and calls it a day; could be a problem with bluray but idfc the numbers are easy to change)
     - (The re-encoding attempts to be as close to the original as possible but there are some things I was not able to do, such as maintain AAC LC SBR for the audio format because it requires a license, so AAC LC it is)
     - And it does it two times. Do I remember why? No, not really. Does it do something different the second time? Idk, it takes a bit longer than first pass. Will I fix it? If i feel like it maybe
8. Runs the second ffmpeg script, pass 2
9. If all is successful, it prompts you to delete the .mbtree and .log files created from the process (No i didnt make it automatic and I probably wont because who car)

Yeah there's a lot of stuff in there that only past me can explain, and I could probably do better if I tried again, but I might as well upload this for if someone else wants it.

Enjoy!

