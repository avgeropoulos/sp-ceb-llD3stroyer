package com.burnoutguard.core

/** A short, plain-language piece of general wellness education. */
data class Article(
    val id: String,
    val title: String,
    val summary: String,
    val minutes: Int,
    val paragraphs: List<String>,
) {
    val byline: String get() = FounderProfile.byline
}

object ArticleLibrary {
    const val DISCLAIMER = "This article is general wellness education. It is not medical advice and is not a substitute for care from your own clinician."

    val all: List<Article> = listOf(
        Article(
            id = "stress-response",
            title = "What your stress response is actually doing",
            summary = "Adrenaline, cortisol, and why the system was built for sprints.",
            minutes = 2,
            paragraphs = listOf(
                "When your brain decides something needs your full attention, it sets off two waves. The first is fast: the sympathetic nervous system releases adrenaline, your heart rate and blood pressure rise, and blood flow shifts toward your muscles. This takes seconds.",
                "The second wave is slower. A chain of signals running from the hypothalamus to the pituitary gland to the adrenal glands, often called the HPA axis, releases cortisol. Cortisol helps free up stored energy and keeps you alert over the following minutes to hours.",
                "This response is useful. It is the reason you can think clearly during a code, a deposition, or a production outage. It was shaped for short bursts followed by a return to baseline.",
                "The trouble with high-pressure work is rarely one intense moment. It is that the moments arrive back to back, and the return to baseline keeps getting skipped. Much of what people describe as feeling worn down is a system that has been asked to sprint for months.",
            ),
        ),
        Article(
            id = "sleep-and-stress",
            title = "Why a bad night makes everything harder",
            summary = "Sleep loss and stress feed each other in both directions.",
            minutes = 2,
            paragraphs = listOf(
                "Sleep and the stress response are tightly linked. Cortisol normally follows a daily rhythm: it peaks shortly after you wake up and falls to its lowest point late in the evening, which helps you fall asleep.",
                "Studies of sleep restriction have found that after short nights, evening cortisol tends to run higher than usual. In other words, the body can behave as if it is under more stress simply because it has slept less.",
                "Sleep loss also changes how the brain handles emotion. Brain imaging research shows that, when people are sleep deprived, the regions that react to threats respond more strongly, while the frontal regions that normally steady those reactions are less engaged. That is part of why small frustrations feel larger after a rough night.",
                "It runs the other way too: a keyed-up evening makes sleep harder to come by. Because the loop feeds itself, a few poor nights in a row are worth noticing early, which is why this app keeps an eye on them.",
            ),
        ),
        Article(
            id = "allostatic-load",
            title = "Allostatic load: how \"fine\" adds up",
            summary = "The wear and tear of adapting, day after day.",
            minutes = 2,
            paragraphs = listOf(
                "Your body is constantly adjusting heart rate, hormones, and energy use to match what the day demands. Researchers call this process allostasis: staying stable by changing.",
                "Adapting has a cost. Allostatic load is the term for the cumulative wear that builds up when the body's stress systems are switched on often, stay on too long, or don't switch off cleanly afterwards.",
                "The idea is helpful because it explains something many professionals recognize. No single shift, trial, or sprint was the problem. Each one was manageable. What changed was the total, and how little time there was between demands.",
                "It also points to what tends to help. Load comes down during genuine recovery: sleep, time away from work, movement, and time with people you like. Those are the things a busy schedule squeezes out first, so they are worth tracking as deliberately as the work itself.",
            ),
        ),
        Article(
            id = "slow-breathing",
            title = "Why slow breathing works",
            summary = "A direct line to the body's braking system.",
            minutes = 2,
            paragraphs = listOf(
                "Most of the stress response runs automatically. Breathing is unusual because it is automatic and also under your control, which makes it one of the few levers you can pull on purpose.",
                "Your heart rate naturally speeds up a little as you breathe in and slows as you breathe out. The slowing is driven largely by the vagus nerve, the main nerve of the parasympathetic nervous system, sometimes described as the body's rest-and-digest side.",
                "When you breathe slowly, and especially when you let the exhale run longer than the inhale, you spend more of each breath in that slowing phase. Studies of slow-paced breathing, at roughly six breaths per minute, have found increases in heart rate variability, a commonly used marker of parasympathetic activity, and many people report feeling calmer afterwards.",
                "It is not a cure for a difficult job. It is a small, reliable way to give your body a signal that the urgent moment has passed. A minute or two is enough to try it.",
            ),
        ),
        Article(
            id = "recovery",
            title = "Recovery is part of the work",
            summary = "Why downtime is maintenance, and what counts.",
            minutes = 2,
            paragraphs = listOf(
                "People in demanding jobs often treat rest as what happens when everything else is finished. Physiologically it is closer to maintenance: the period when the systems you leaned on all day return to baseline.",
                "Research on recovery from work points to a few experiences that matter most. One is psychological detachment, which means mentally switching off from work, not only leaving the building. Others are relaxation, doing something that absorbs you, and having some say over how you spend the time.",
                "By that standard, an evening spent half-watching a show while answering messages is not much of a recovery period, even though you were on the couch. Twenty minutes fully away from work can do more than two hours of being on call in your head.",
                "This is why the morning check-in asks about real downtime. The question is not whether you stopped working, it is whether you got a stretch of time that felt like your own.",
            ),
        ),
        Article(
            id = "breaks",
            title = "The case for an actual lunch break",
            summary = "Short pauses protect attention across a long day.",
            minutes = 2,
            paragraphs = listOf(
                "Skipping lunch feels efficient. In practice, sustained attention is a limited resource, and it fades across long stretches of unbroken work. Errors go up, and decisions take longer.",
                "Studies of breaks during the workday, including very short ones, tend to find that people feel less fatigued and more energetic afterwards, and in many cases perform as well or better despite the time away.",
                "What you do with the break matters. Stepping away from your workspace, moving a little, getting some daylight, and eating without a screen all help more than scrolling at your desk. So does choosing the break yourself, when the job allows it.",
                "In clinical work, law, emergency response, and software, the days when a break feels impossible are usually the days it would help most. A reminder is a small thing, and it is often enough.",
            ),
        ),
        Article(
            id = "body-signals",
            title = "How stress shows up in the body",
            summary = "Tight shoulders and an uneasy stomach have an explanation.",
            minutes = 2,
            paragraphs = listOf(
                "The stress response prepares the body to act. Muscles brace, particularly in the neck, shoulders, and jaw. When that bracing lasts for hours, it is commonly felt as tightness, and for some people as a tension-type headache.",
                "Digestion is also affected. The gut has its own dense network of nerves and is in constant conversation with the brain. During stress, the body turns its attention away from digestion, which is one reason a hard week can come with an unsettled stomach or a changed appetite.",
                "These sensations are common and usually ordinary. Noticing them is still useful, because the body often registers a heavy stretch before the mind admits it.",
                "This app lets you note everyday body signals so you can see your own patterns over time. It does not interpret them, and it cannot tell you what is causing them. Anything that is severe, new, persistent, or worrying deserves a conversation with your own clinician.",
            ),
        ),
        Article(
            id = "burnout",
            title = "What burnout is, and what it is not",
            summary = "A workplace phenomenon with three recognizable parts.",
            minutes = 2,
            paragraphs = listOf(
                "The World Health Organization describes burnout in its International Classification of Diseases as an occupational phenomenon, resulting from chronic workplace stress that has not been successfully managed. It is specifically not classified as a medical condition.",
                "The description has three parts: feelings of energy depletion or exhaustion, increased mental distance from your job or feelings of negativity or cynicism about it, and a reduced sense of professional effectiveness.",
                "Two things follow from that definition. First, burnout is about the fit between a person and their work, so it is not a personal failing, and individual habits are only part of the picture. Workload, control, and support matter a great deal.",
                "Second, feeling exhausted or low can have many causes, and an app cannot sort them out. Burnout Guard is a tool for noticing patterns in your own check-ins. If you have been feeling persistently down, hopeless, or unlike yourself, please talk with a clinician or someone you trust.",
            ),
        ),
    )
}
