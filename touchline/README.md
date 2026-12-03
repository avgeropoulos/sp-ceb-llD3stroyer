# Touchline

A soccer coaching app. Show your team a moment from a game, then ask them what they would do.

Open `index.html` in any browser. It is a single file with no build step and no server, and it works
on phones, tablets and laptops.

## How it works

The home screen lists your plays. Each one has **▶ Play** and **✎ Edit**.

**Making a play** takes three steps, shown as tabs at the top of the editor:

1. **Players**: pick a team size (5, 7 or 11) for blue and red, or add players one at a time, and
   drag everyone to where the play starts. You can zoom in on half the pitch.
2. **Moves**: each move is one moment of the play. Drag the players and the ball to where they end
   up and say what happens. Arrows show who moved, and **▶ Watch it** animates the whole play.
3. **Question** (optional): pause the play after any move and ask a multiple-choice question. The
   📍 button puts an answer on the pitch as a letter players can tap.

**▶ Try it** runs the play the way your players will see it, and **Share** copies a link that opens
straight into the play. For the link to work for others, the page must be online (for example on
GitHub Pages).

**Playing** runs the play, stops at each question, shows whether the answer was right and why, then
carries on. A score is shown at the end.

Plays are saved in the browser. The links at the bottom of the home screen back them up to a file,
restore them, and add the three example plays again.

![Home](docs/home.png)

![Question](docs/quiz.png)
