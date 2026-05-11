// =============================================================================
// STEPS 1-3 & 5-12: COMPLETE QUESTION SETS
// Deep, Transformative Recovery Questions
// Total: ~180 additional questions across 11 steps
// =============================================================================

import 'step_question_model.dart';
// =============================================================================
// STEP 1: POWERLESSNESS & UNMANAGEABILITY (20 questions)
// Theme: Acceptance
// =============================================================================

final List<StepQuestion> step1Questions = [
  StepQuestion(
    id: 's1_q1',
    label: 'Question 1',
    stepNumber: 1,
    category: 'powerlessness',
    prompt:
        'Describe the first time you realized you couldn\'t stop using once you started. '
        'What happened, and what did you tell yourself about that loss of control?',
  ),
  StepQuestion(
    id: 's1_q2',
    label: 'Question 2',
    stepNumber: 1,
    category: 'powerlessness',
    prompt:
        'Give three specific examples of times you tried to control your using and failed. '
        'What methods did you try, and what was the result?',
  ),
  StepQuestion(
    id: 's1_q3',
    label: 'Question 3',
    stepNumber: 1,
    category: 'powerlessness',
    prompt:
        'When did you cross the line from "I use to have fun" to "I use to function"? '
        'Describe that shift and what you lost in the process.',
  ),
  StepQuestion(
    id: 's1_q4',
    label: 'Question 4',
    stepNumber: 1,
    category: 'powerlessness',
    prompt:
        'What rules did you create to try to manage your addiction—only on weekends, '
        'never alone, only certain substances? How long did you follow those rules?',
  ),
  StepQuestion(
    id: 's1_q5',
    label: 'Question 5',
    stepNumber: 1,
    category: 'powerlessness',
    prompt:
        'Describe a time you swore you\'d never use again—and then used within hours or days. '
        'What broke your resolve?',
  ),
  StepQuestion(
    id: 's1_q6',
    label: 'Question 6',
    stepNumber: 1,
    category: 'unmanageability',
    prompt:
        'List 10 specific ways your life became unmanageable because of your addiction. '
        'Include health, relationships, work, finances, legal, and emotional consequences.',
  ),
  StepQuestion(
    id: 's1_q7',
    label: 'Question 7',
    stepNumber: 1,
    category: 'unmanageability',
    prompt:
        'What job, relationship, or opportunity did you lose because of your addiction? '
        'At the time, what excuse did you make for losing it?',
  ),
  StepQuestion(
    id: 's1_q8',
    label: 'Question 8',
    stepNumber: 1,
    category: 'unmanageability',
    prompt:
        'Describe your financial situation at the height of your addiction. '
        'What did you spend on substances vs. what you needed to spend on life?',
  ),
  StepQuestion(
    id: 's1_q9',
    label: 'Question 9',
    stepNumber: 1,
    category: 'unmanageability',
    prompt:
        'What physical health consequences did you experience? Describe your worst physical moment—'
        'hospital, overdose, injury, illness.',
  ),
  StepQuestion(
    id: 's1_q10',
    label: 'Question 10',
    stepNumber: 1,
    category: 'unmanageability',
    prompt:
        'Describe your mental and emotional state during active addiction. What were you '
        'most often feeling—anxiety, depression, rage, numbness, terror?',
  ),
  StepQuestion(
    id: 's1_q11',
    label: 'Question 11',
    stepNumber: 1,
    category: 'unmanageability',
    prompt:
        'Who were you before addiction, and who did you become? What parts of yourself '
        'did you lose that you want back?',
  ),
  StepQuestion(
    id: 's1_q12',
    label: 'Question 12',
    stepNumber: 1,
    category: 'unmanageability',
    prompt:
        'What promises did you break to yourself and others? List at least 5 broken promises '
        'and who you hurt with each one.',
  ),
  StepQuestion(
    id: 's1_q13',
    label: 'Question 13',
    stepNumber: 1,
    category: 'denial',
    prompt:
        'What lies did you tell yourself to justify continuing to use? '
        '"I can stop anytime," "I\'m not that bad," "Everyone does this"—what were yours?',
  ),
  StepQuestion(
    id: 's1_q14',
    label: 'Question 14',
    stepNumber: 1,
    category: 'denial',
    prompt:
        'Who tried to tell you that you had a problem, and how did you react? '
        'Describe a specific intervention or confrontation that you denied or dismissed.',
  ),
  StepQuestion(
    id: 's1_q15',
    label: 'Question 15',
    stepNumber: 1,
    category: 'denial',
    prompt:
        'What was your "bottom"—the moment you finally admitted powerlessness? '
        'Describe the circumstances and what finally broke through your denial.',
  ),
  StepQuestion(
    id: 's1_q16',
    label: 'Question 16',
    stepNumber: 1,
    category: 'acceptance',
    prompt:
        'Write an admission statement: "I am powerless over [substance/behavior], and my life '
        'has become unmanageable." What does it feel like to say that without qualifiers or excuses?',
  ),
  StepQuestion(
    id: 's1_q17',
    label: 'Question 17',
    stepNumber: 1,
    category: 'acceptance',
    prompt:
        'What do you gain by admitting powerlessness? What does surrender feel like?',
  ),
  StepQuestion(
    id: 's1_q18',
    label: 'Question 18',
    stepNumber: 1,
    category: 'acceptance',
    prompt:
        'What are you most afraid will happen if you truly accept that you can never use again? '
        'What does "never" feel like?',
  ),
  StepQuestion(
    id: 's1_q19',
    label: 'Question 19',
    stepNumber: 1,
    category: 'acceptance',
    prompt:
        'Looking at your entire history with addiction, what evidence do you have that you '
        'CAN control it? Now, what evidence do you have that you CAN\'T? Be rigorously honest.',
  ),
  StepQuestion(
    id: 's1_q20',
    label: 'Question 20',
    stepNumber: 1,
    category: 'acceptance',
    prompt:
        'Step 1 is about acceptance, not shame. Write a compassionate letter to yourself '
        'acknowledging your powerlessness without judgment. What would self-compassion say to you?',
  ),
];

// =============================================================================
// STEP 2: CAME TO BELIEVE (20 questions)
// Theme: Hope
// =============================================================================

final List<StepQuestion> step2Questions = [
  StepQuestion(
    id: 's2_q1',
    label: 'Question 1',
    stepNumber: 2,
    category: 'belief',
    prompt:
        'What does "Higher Power" mean to you? Describe it without using religious language '
        'if that doesn\'t resonate. What would a power greater than yourself look like?',
  ),
  StepQuestion(
    id: 's2_q2',
    label: 'Question 2',
    stepNumber: 2,
    category: 'belief',
    prompt:
        'If you struggle with the concept of God, what has given you hope during your darkest moments? '
        'Nature, music, love, recovery community—what connects you to something larger?',
  ),
  StepQuestion(
    id: 's2_q3',
    label: 'Question 3',
    stepNumber: 2,
    category: 'belief',
    prompt:
        'Describe a time you witnessed something you couldn\'t explain—synchronicity, grace, '
        'a miracle, unexpected help. What did that experience teach you about power beyond yourself?',
  ),
  StepQuestion(
    id: 's2_q4',
    label: 'Question 4',
    stepNumber: 2,
    category: 'belief',
    prompt:
        'What religious or spiritual wounds do you carry? How has organized religion or '
        'spiritual abuse affected your ability to believe in a loving Higher Power?',
  ),
  StepQuestion(
    id: 's2_q5',
    label: 'Question 5',
    stepNumber: 2,
    category: 'belief',
    prompt:
        'If you had to describe your ideal Higher Power, what qualities would they have? '
        'Compassionate, nonjudgmental, present, forgiving—build your own concept.',
  ),
  StepQuestion(
    id: 's2_q6',
    label: 'Question 6',
    stepNumber: 2,
    category: 'sanity',
    prompt:
        'Step 2 says "restore us to sanity." What does sanity look like for you? '
        'What would your life be like if you were free from the insanity of addiction?',
  ),
  StepQuestion(
    id: 's2_q7',
    label: 'Question 7',
    stepNumber: 2,
    category: 'sanity',
    prompt:
        'Describe the insanity of your addiction. What irrational thoughts and behaviors '
        'did you repeat while expecting different results?',
  ),
  StepQuestion(
    id: 's2_q8',
    label: 'Question 8',
    stepNumber: 2,
    category: 'sanity',
    prompt:
        'What does it mean to be "restored"? What parts of yourself existed before addiction '
        'that you want to recover? Who were you at your core?',
  ),
  StepQuestion(
    id: 's2_q9',
    label: 'Question 9',
    stepNumber: 2,
    category: 'hope',
    prompt:
        'When did you first feel a glimmer of hope that recovery was possible? '
        'Describe that moment and what or who gave you that hope.',
  ),
  StepQuestion(
    id: 's2_q10',
    label: 'Question 10',
    stepNumber: 2,
    category: 'hope',
    prompt:
        'Who in recovery do you look at and think, "If they can do it, maybe I can too"? '
        'What about their story gives you hope?',
  ),
  StepQuestion(
    id: 's2_q11',
    label: 'Question 11',
    stepNumber: 2,
    category: 'hope',
    prompt:
        'What evidence have you seen that a power greater than yourself is already at work? '
        'How did you get to recovery? List every "coincidence" that brought you here.',
  ),
  StepQuestion(
    id: 's2_q12',
    label: 'Question 12',
    stepNumber: 2,
    category: 'surrender',
    prompt:
        'What does it mean to surrender to a Higher Power? What\'s the difference between '
        'surrendering and giving up?',
  ),
  StepQuestion(
    id: 's2_q13',
    label: 'Question 13',
    stepNumber: 2,
    category: 'surrender',
    prompt:
        'What have you been trying to control that you need to let go of? Make a list of '
        'everything you\'re clinging to that exhausts you.',
  ),
  StepQuestion(
    id: 's2_q14',
    label: 'Question 14',
    stepNumber: 2,
    category: 'surrender',
    prompt:
        'What are you most afraid will happen if you let go of control and trust a Higher Power? '
        'What\'s the worst-case scenario your mind creates?',
  ),
  StepQuestion(
    id: 's2_q15',
    label: 'Question 15',
    stepNumber: 2,
    category: 'trust',
    prompt:
        'Describe a time you trusted something or someone and it worked out. What made you '
        'willing to trust? How can you apply that willingness to trusting a Higher Power now?',
  ),
  StepQuestion(
    id: 's2_q16',
    label: 'Question 16',
    stepNumber: 2,
    category: 'trust',
    prompt:
        'What would your life look like if you truly believed a loving power was guiding you? '
        'How would your daily decisions, fears, and relationships change?',
  ),
  StepQuestion(
    id: 's2_q17',
    label: 'Question 17',
    stepNumber: 2,
    category: 'practice',
    prompt:
        'How can you connect with your Higher Power daily? Prayer, meditation, nature, music, '
        'service—what practices feel authentic to you?',
  ),
  StepQuestion(
    id: 's2_q18',
    label: 'Question 18',
    stepNumber: 2,
    category: 'practice',
    prompt:
        'Write a prayer or intention to your Higher Power. What do you need help with today? '
        'What do you want to surrender?',
  ),
  StepQuestion(
    id: 's2_q19',
    label: 'Question 19',
    stepNumber: 2,
    category: 'belief',
    prompt:
        'Step 2 says "came to believe." It\'s a process, not a destination. Where are you in '
        'that process—doubtful, curious, hopeful, trusting? It\'s okay to be wherever you are.',
  ),
  StepQuestion(
    id: 's2_q20',
    label: 'Question 20',
    stepNumber: 2,
    category: 'hope',
    prompt:
        'Write a letter to yourself one year from now in recovery. What do you hope to tell '
        'your future self about how your Higher Power showed up for you?',
  ),
];

// =============================================================================
// STEP 3: DECISION TO TURN IT OVER (20 questions)
// Theme: Faith
// =============================================================================

final List<StepQuestion> step3Questions = [
  StepQuestion(
    id: 's3_q1',
    label: 'Question 1',
    stepNumber: 3,
    category: 'decision',
    prompt:
        'Step 3 requires a decision. Are you ready to turn your will and your life over to '
        'the care of your Higher Power? If yes, what are you committing to? If not yet, what\'s stopping you?',
  ),
  StepQuestion(
    id: 's3_q2',
    label: 'Question 2',
    stepNumber: 3,
    category: 'decision',
    prompt:
        'What does "turning your will over" actually mean in practice? Give concrete examples '
        'of what that would look like in your daily life.',
  ),
  StepQuestion(
    id: 's3_q3',
    label: 'Question 3',
    stepNumber: 3,
    category: 'will',
    prompt:
        'What has your will brought you so far? Make a list of outcomes when you were in charge. '
        'Be honest about what self-will has cost you.',
  ),
  StepQuestion(
    id: 's3_q4',
    label: 'Question 4',
    stepNumber: 3,
    category: 'will',
    prompt:
        'What areas of your life are you most unwilling to surrender? Money, relationships, career, '
        'image—what do you want to keep controlling?',
  ),
  StepQuestion(
    id: 's3_q5',
    label: 'Question 5',
    stepNumber: 3,
    category: 'will',
    prompt:
        'Describe a time your stubborn self-will kept you in pain longer than necessary. '
        'What would have changed if you\'d surrendered sooner?',
  ),
  StepQuestion(
    id: 's3_q6',
    label: 'Question 6',
    stepNumber: 3,
    category: 'fear',
    prompt:
        'What are you afraid will happen if you turn your life over to your Higher Power? '
        'List every fear, no matter how irrational it seems.',
  ),
  StepQuestion(
    id: 's3_q7',
    label: 'Question 7',
    stepNumber: 3,
    category: 'fear',
    prompt:
        'What do you believe you\'ll have to give up if you surrender? What perceived "benefits" '
        'of your old life are you afraid of losing?',
  ),
  StepQuestion(
    id: 's3_q8',
    label: 'Question 8',
    stepNumber: 3,
    category: 'trust',
    prompt:
        'Do you trust that your Higher Power wants what\'s best for you? If not, where does '
        'that distrust come from—childhood, past betrayals, religious trauma?',
  ),
  StepQuestion(
    id: 's3_q9',
    label: 'Question 9',
    stepNumber: 3,
    category: 'trust',
    prompt:
        'What would need to happen for you to fully trust your Higher Power with your life? '
        'What reassurance are you waiting for?',
  ),
  StepQuestion(
    id: 's3_q10',
    label: 'Question 10',
    stepNumber: 3,
    category: 'surrender',
    prompt:
        'Describe what complete surrender would feel like. Not giving up, but letting go. '
        'What would be different about how you move through your day?',
  ),
  StepQuestion(
    id: 's3_q11',
    label: 'Question 11',
    stepNumber: 3,
    category: 'surrender',
    prompt:
        'What does "care of God as we understood Him" mean to you? How does your Higher Power care for you? '
        'What evidence have you seen of that care?',
  ),
  StepQuestion(
    id: 's3_q12',
    label: 'Question 12',
    stepNumber: 3,
    category: 'practice',
    prompt:
        'Write a personal Step 3 prayer. What are you turning over today? Use your own words, '
        'make it authentic to your relationship with your Higher Power.',
  ),
  StepQuestion(
    id: 's3_q13',
    label: 'Question 13',
    stepNumber: 3,
    category: 'practice',
    prompt:
        'How will you know if you\'re living in your will vs. your Higher Power\'s will? '
        'What signs or feelings indicate you\'ve taken control back?',
  ),
  StepQuestion(
    id: 's3_q14',
    label: 'Question 14',
    stepNumber: 3,
    category: 'practice',
    prompt:
        'What daily practice will help you remember to surrender? Morning prayer, meditation, '
        'reading, checking in with a sponsor—what will keep you grounded?',
  ),
  StepQuestion(
    id: 's3_q15',
    label: 'Question 15',
    stepNumber: 3,
    category: 'resistance',
    prompt:
        'Where do you feel the most resistance to Step 3? What part of you is fighting surrender? '
        'Listen to that resistance without judgment—what is it protecting you from?',
  ),
  StepQuestion(
    id: 's3_q16',
    label: 'Question 16',
    stepNumber: 3,
    category: 'resistance',
    prompt:
        'What would you need to believe about your Higher Power to fully surrender? '
        'Complete this sentence: "I could surrender if I believed that God/HP is…"',
  ),
  StepQuestion(
    id: 's3_q17',
    label: 'Question 17',
    stepNumber: 3,
    category: 'outcomes',
    prompt:
        'How do you think your life will be different if you genuinely turn it over? '
        'What do you hope will change? What do you hope will stay the same?',
  ),
  StepQuestion(
    id: 's3_q18',
    label: 'Question 18',
    stepNumber: 3,
    category: 'outcomes',
    prompt:
        'Describe what peace would feel like. If you truly surrendered and found peace, '
        'what would that be like in your body, mind, and daily life?',
  ),
  StepQuestion(
    id: 's3_q19',
    label: 'Question 19',
    stepNumber: 3,
    category: 'commitment',
    prompt:
        'Are you willing to make this decision—to turn your will and life over—even if '
        'you\'re scared, even if you don\'t fully understand it? Write your commitment.',
  ),
  StepQuestion(
    id: 's3_q20',
    label: 'Question 20',
    stepNumber: 3,
    category: 'commitment',
    prompt:
        'Step 3 is the foundation for all the work that follows. If you\'re ready, write: '
        '"Today I make a decision to turn my will and my life over to the care of my Higher Power. '
        'I am willing to be shown the way." Sign and date it.',
  ),
];

// =============================================================================
// STEP 5: ADMISSION (15 questions)
// Theme: Integrity
// =============================================================================

final List<StepQuestion> step5Questions = [
  StepQuestion(
    id: 's5_q1',
    label: 'Question 1',
    stepNumber: 5,
    category: 'preparation',
    prompt:
        'You\'ve completed your Step 4 inventory. As you prepare to share it in Step 5, '
        'how are you feeling—nervous, relieved, scared, hopeful? Write honestly.',
  ),
  StepQuestion(
    id: 's5_q2',
    label: 'Question 2',
    stepNumber: 5,
    category: 'preparation',
    prompt:
        'Who will you share your Fifth Step with—sponsor, therapist, clergy, trusted person? '
        'Why did you choose them? Do you trust them to hold your story with compassion?',
  ),
  StepQuestion(
    id: 's5_q3',
    label: 'Question 3',
    stepNumber: 5,
    category: 'fear',
    prompt:
        'What are you most afraid to reveal in your Step 5? What secret do you believe '
        'will make the other person reject or judge you?',
  ),
  StepQuestion(
    id: 's5_q4',
    label: 'Question 4',
    stepNumber: 5,
    category: 'fear',
    prompt:
        'Step 5 requires admitting to another human being the exact nature of your wrongs. '
        'What makes it important to tell another person, not just God and yourself?',
  ),
  StepQuestion(
    id: 's5_q5',
    label: 'Question 5',
    stepNumber: 5,
    category: 'shame',
    prompt:
        'What shame are you carrying that you\'ve never spoken aloud? Write it here first, '
        'in this safe space. Let it exist on paper before you share it with another person.',
  ),
  StepQuestion(
    id: 's5_q6',
    label: 'Question 6',
    stepNumber: 5,
    category: 'shame',
    prompt:
        'Shame thrives in secrecy. How do you imagine it will feel to finally speak your truth out loud? '
        'What do you hope will happen when you do?',
  ),
  StepQuestion(
    id: 's5_q7',
    label: 'Question 7',
    stepNumber: 5,
    category: 'honesty',
    prompt:
        'Have you been completely honest in your Step 4, or are there things you left out? '
        'What would complete honesty require you to add?',
  ),
  StepQuestion(
    id: 's5_q8',
    label: 'Question 8',
    stepNumber: 5,
    category: 'honesty',
    prompt:
        'Step 5 is about rigorous honesty. Where have you been holding back, minimizing, '
        'or justifying in your inventory? Go back and add what you\'ve been avoiding.',
  ),
  StepQuestion(
    id: 's5_q9',
    label: 'Question 9',
    stepNumber: 5,
    category: 'acceptance',
    prompt:
        'What will it take for you to accept yourself after revealing everything in Step 5? '
        'Can you love yourself even knowing all of your wrongs?',
  ),
  StepQuestion(
    id: 's5_q10',
    label: 'Question 10',
    stepNumber: 5,
    category: 'acceptance',
    prompt:
        'Write a statement of self-acceptance: "I admit the exact nature of my wrongs. '
        'I am flawed, I have caused harm, AND I am worthy of love and recovery."',
  ),
  StepQuestion(
    id: 's5_q11',
    label: 'Question 11',
    stepNumber: 5,
    category: 'relief',
    prompt:
        'After your Step 5, reflect: How does it feel to have shared everything? '
        'Did the other person reject you as you feared, or did they accept you?',
  ),
  StepQuestion(
    id: 's5_q12',
    label: 'Question 12',
    stepNumber: 5,
    category: 'relief',
    prompt:
        'What secrets have you carried alone that no longer have power over you now that '
        'they\'ve been spoken? List them and acknowledge their loss of power.',
  ),
  StepQuestion(
    id: 's5_q13',
    label: 'Question 13',
    stepNumber: 5,
    category: 'patterns',
    prompt:
        'After hearing your inventory out loud, what patterns do you see clearly now? '
        'What themes repeat across your resentments, fears, and harms?',
  ),
  StepQuestion(
    id: 's5_q14',
    label: 'Question 14',
    stepNumber: 5,
    category: 'patterns',
    prompt:
        'What character defects showed up most often in your inventory? '
        'Selfishness, dishonesty, fear, pride—what are your core defects?',
  ),
  StepQuestion(
    id: 's5_q15',
    label: 'Question 15',
    stepNumber: 5,
    category: 'readiness',
    prompt:
        'You\'ve admitted everything. You\'ve been witnessed and accepted. Now you know what needs to change. '
        'Are you ready for Steps 6 and 7? Write your commitment to continue.',
  ),
];

// =============================================================================
// STEP 6: ENTIRELY READY (15 questions)
// Theme: Willingness
// =============================================================================

final List<StepQuestion> step6Questions = [
  StepQuestion(
    id: 's6_q1',
    label: 'Question 1',
    stepNumber: 6,
    category: 'readiness',
    prompt:
        'List all your character defects that you identified in Steps 4 and 5. '
        'For each one, rate your readiness to let it go on a scale of 1-10.',
  ),
  StepQuestion(
    id: 's6_q2',
    label: 'Question 2',
    stepNumber: 6,
    category: 'readiness',
    prompt:
        'Which character defect are you MOST willing to release? Why that one? '
        'What has it cost you that makes you ready to let it go?',
  ),
  StepQuestion(
    id: 's6_q3',
    label: 'Question 3',
    stepNumber: 6,
    category: 'resistance',
    prompt:
        'Which character defect are you LEAST willing to release? Be honest—what perceived benefit '
        'does it give you? How does it protect you?',
  ),
  StepQuestion(
    id: 's6_q4',
    label: 'Question 4',
    stepNumber: 6,
    category: 'resistance',
    prompt:
        'What would you lose if you let go of your character defects? Identity, control, safety, '
        'familiarity—what are you afraid will disappear with them?',
  ),
  StepQuestion(
    id: 's6_q5',
    label: 'Question 5',
    stepNumber: 6,
    category: 'fear',
    prompt:
        'Who would you be without your defects? Describe the person you\'re afraid you might become '
        'if you\'re no longer defined by selfishness, fear, dishonesty, or anger.',
  ),
  StepQuestion(
    id: 's6_q6',
    label: 'Question 6',
    stepNumber: 6,
    category: 'purpose',
    prompt:
        'For each major character defect, ask: What was its original purpose? '
        'How did it try to keep you safe? Can you thank it for protecting you before you let it go?',
  ),
  StepQuestion(
    id: 's6_q7',
    label: 'Question 7',
    stepNumber: 6,
    category: 'willingness',
    prompt:
        'Step 6 asks if you\'re "entirely ready." You don\'t have to be perfect or fearless—'
        'but are you willing to be willing? Write your honest answer.',
  ),
  StepQuestion(
    id: 's6_q8',
    label: 'Question 8',
    stepNumber: 6,
    category: 'willingness',
    prompt:
        'What would "entirely ready" feel like? Not partially, not "maybe later"—what would '
        'complete willingness to change require from you?',
  ),
  StepQuestion(
    id: 's6_q9',
    label: 'Question 9',
    stepNumber: 6,
    category: 'consequences',
    prompt:
        'If you DON\'T let go of your character defects, what will your life look like in 5 years? '
        'Be specific. What relationships, opportunities, and peace will you lose?',
  ),
  StepQuestion(
    id: 's6_q10',
    label: 'Question 10',
    stepNumber: 6,
    category: 'vision',
    prompt:
        'If you DO let go of your character defects, what will your life look like in 5 years? '
        'What becomes possible when you\'re no longer controlled by fear, selfishness, and dishonesty?',
  ),
  StepQuestion(
    id: 's6_q11',
    label: 'Question 11',
    stepNumber: 6,
    category: 'practice',
    prompt:
        'How can you practice willingness today? What\'s one small way you can act opposite '
        'to a character defect—be generous instead of selfish, honest instead of deceitful?',
  ),
  StepQuestion(
    id: 's6_q12',
    label: 'Question 12',
    stepNumber: 6,
    category: 'prayer',
    prompt:
        'Write a prayer asking for willingness. "God, I am willing to be willing to release '
        '[character defect]. Please help me let go." Make it your own.',
  ),
  StepQuestion(
    id: 's6_q13',
    label: 'Question 13',
    stepNumber: 6,
    category: 'surrender',
    prompt:
        'What does it mean to let God remove your defects, rather than trying to fix yourself? '
        'How is that different from self-improvement or willpower?',
  ),
  StepQuestion(
    id: 's6_q14',
    label: 'Question 14',
    stepNumber: 6,
    category: 'patience',
    prompt:
        'Character defects don\'t disappear overnight. Are you willing to be patient with yourself '
        'as God removes them at the pace that\'s right? What would self-compassion look like?',
  ),
  StepQuestion(
    id: 's6_q15',
    label: 'Question 15',
    stepNumber: 6,
    category: 'commitment',
    prompt:
        'Are you entirely ready? If yes, write: "I am entirely ready to have God remove all these '
        'defects of character." If not yet, what do you still need to become ready?',
  ),
];

// =============================================================================
// STEP 7: HUMBLY ASKED (12 questions)
// Theme: Humility
// =============================================================================

final List<StepQuestion> step7Questions = [
  StepQuestion(
    id: 's7_q1',
    label: 'Question 1',
    stepNumber: 7,
    category: 'humility',
    prompt:
        'What does humility mean to you? Is it weakness, or is it honest self-awareness? '
        'Redefine humility in your own words.',
  ),
  StepQuestion(
    id: 's7_q2',
    label: 'Question 2',
    stepNumber: 7,
    category: 'humility',
    prompt:
        'Where has pride kept you from asking for help? Describe a time your ego blocked you '
        'from receiving support, guidance, or grace.',
  ),
  StepQuestion(
    id: 's7_q3',
    label: 'Question 3',
    stepNumber: 7,
    category: 'asking',
    prompt:
        'Step 7 requires asking. Not demanding, not bargaining—humbly asking. '
        'What makes it hard for you to ask for help? Where does that resistance come from?',
  ),
  StepQuestion(
    id: 's7_q4',
    label: 'Question 4',
    stepNumber: 7,
    category: 'asking',
    prompt:
        'Do you believe you\'re worthy of having your shortcomings removed? Or do you secretly '
        'believe you deserve to suffer? Write the truth.',
  ),
  StepQuestion(
    id: 's7_q5',
    label: 'Question 5',
    stepNumber: 7,
    category: 'prayer',
    prompt:
        'Write your Step 7 prayer. Ask your Higher Power to remove each shortcoming by name. '
        'Be specific, be humble, be honest. This is your prayer—make it yours.',
  ),
  StepQuestion(
    id: 's7_q6',
    label: 'Question 6',
    stepNumber: 7,
    category: 'prayer',
    prompt:
        'After asking for removal of your shortcomings, sit in silence. What do you feel? '
        'Lightness, fear, relief, resistance? Describe the experience.',
  ),
  StepQuestion(
    id: 's7_q7',
    label: 'Question 7',
    stepNumber: 7,
    category: 'action',
    prompt:
        'Prayer is not passive—it requires action. What actions can you take today that align with '
        'removing your character defects? Be specific.',
  ),
  StepQuestion(
    id: 's7_q8',
    label: 'Question 8',
    stepNumber: 7,
    category: 'action',
    prompt:
        'When you notice a character defect arising, what will you do instead? Create a plan: '
        '"When I feel [defect], I will [pause/pray/call sponsor/act opposite]."',
  ),
  StepQuestion(
    id: 's7_q9',
    label: 'Question 9',
    stepNumber: 7,
    category: 'patience',
    prompt:
        'Some shortcomings will be removed quickly; others will take years. Can you accept that? '
        'What would it look like to trust the process?',
  ),
  StepQuestion(
    id: 's7_q10',
    label: 'Question 10',
    stepNumber: 7,
    category: 'progress',
    prompt:
        'What character defect has already begun to lose its grip on you since starting recovery? '
        'Celebrate that progress—no matter how small.',
  ),
  StepQuestion(
    id: 's7_q11',
    label: 'Question 11',
    stepNumber: 7,
    category: 'gratitude',
    prompt:
        'Who have you become in the process of Steps 1-7? Compare yourself to who you were at Step 1. '
        'What has shifted? What are you grateful for?',
  ),
  StepQuestion(
    id: 's7_q12',
    label: 'Question 12',
    stepNumber: 7,
    category: 'commitment',
    prompt:
        'Step 7 is a daily practice. Every morning, you can humbly ask God to remove your shortcomings. '
        'Will you commit to this practice? Write your commitment here.',
  ),
];

// =============================================================================
// STEP 8: MADE A LIST (18 questions)
// Theme: Discipline
// =============================================================================

final List<StepQuestion> step8Questions = [
  StepQuestion(
    id: 's8_q1',
    label: 'Question 1',
    stepNumber: 8,
    category: 'list',
    prompt:
        'Go back to your Step 4 "harms done" section. List every person you harmed. '
        'This is your Step 8 list. Don\'t evaluate willingness yet—just make the list.',
  ),
  StepQuestion(
    id: 's8_q2',
    label: 'Question 2',
    stepNumber: 8,
    category: 'list',
    prompt:
        'Who did you harm financially—debts, theft, broken promises? Add them to your list '
        'with specific amounts or actions owed.',
  ),
  StepQuestion(
    id: 's8_q3',
    label: 'Question 3',
    stepNumber: 8,
    category: 'list',
    prompt:
        'Who did you harm emotionally—through lies, betrayal, neglect, or cruelty? '
        'Add every name, even if you think they "got over it."',
  ),
  StepQuestion(
    id: 's8_q4',
    label: 'Question 4',
    stepNumber: 8,
    category: 'list',
    prompt:
        'Who did you harm through your absence—children, partners, friends you abandoned? '
        'Add them to your list.',
  ),
  StepQuestion(
    id: 's8_q5',
    label: 'Question 5',
    stepNumber: 8,
    category: 'list',
    prompt:
        'Who did you harm through your active addiction—people you involved in your chaos, '
        'enabled with, or dragged down? Add them.',
  ),
  StepQuestion(
    id: 's8_q6',
    label: 'Question 6',
    stepNumber: 8,
    category: 'difficult',
    prompt:
        'Who is on your list that you absolutely do NOT want to make amends to? Who do you still resent? '
        'Be honest—keep them on the list anyway.',
  ),
  StepQuestion(
    id: 's8_q7',
    label: 'Question 7',
    stepNumber: 8,
    category: 'difficult',
    prompt:
        'Who harmed YOU but is also on your list because you harmed them too? This is the hardest work—'
        'focusing on YOUR part, not theirs. Can you do that?',
  ),
  StepQuestion(
    id: 's8_q8',
    label: 'Question 8',
    stepNumber: 8,
    category: 'self',
    prompt:
        'Add YOURSELF to your Step 8 list. What amends do you owe yourself for the harm you caused '
        'your own body, mind, spirit, and potential?',
  ),
  StepQuestion(
    id: 's8_q9',
    label: 'Question 9',
    stepNumber: 8,
    category: 'willingness',
    prompt:
        'Step 8 asks you to become "willing" to make amends. For each person on your list, '
        'rate your current willingness from 1-10. Be honest.',
  ),
  StepQuestion(
    id: 's8_q10',
    label: 'Question 10',
    stepNumber: 8,
    category: 'willingness',
    prompt:
        'For the people you rated below a 5, what would it take to increase your willingness? '
        'Prayer, time, perspective—what do you need?',
  ),
  StepQuestion(
    id: 's8_q11',
    label: 'Question 11',
    stepNumber: 8,
    category: 'fear',
    prompt:
        'What are you most afraid will happen when you make amends? Rejection, anger, legal consequences, '
        'loss of relationships? List every fear.',
  ),
  StepQuestion(
    id: 's8_q12',
    label: 'Question 12',
    stepNumber: 8,
    category: 'fear',
    prompt:
        'Who on your list do you fear making amends to most? Why? What\'s the worst-case scenario '
        'your mind creates?',
  ),
  StepQuestion(
    id: 's8_q13',
    label: 'Question 13',
    stepNumber: 8,
    category: 'deceased',
    prompt:
        'Is there anyone on your list who has died? You can still make amends. Write what you would say '
        'to them if they were here. This counts.',
  ),
  StepQuestion(
    id: 's8_q14',
    label: 'Question 14',
    stepNumber: 8,
    category: 'indirect',
    prompt:
        'Is there anyone you harmed who you cannot directly contact (ex, restraining order, unsafe, unknown location)? '
        'You can make indirect amends. How might you do that?',
  ),
  StepQuestion(
    id: 's8_q15',
    label: 'Question 15',
    stepNumber: 8,
    category: 'exceptions',
    prompt:
        'Step 8 says "except when to do so would injure them or others." Who on your list might be harmed '
        'by your amends? Discuss these with your sponsor before proceeding.',
  ),
  StepQuestion(
    id: 's8_q16',
    label: 'Question 16',
    stepNumber: 8,
    category: 'readiness',
    prompt:
        'Review your entire Step 8 list. Is it complete? Have you listed everyone, including yourself? '
        'If not, go back and add who\'s missing.',
  ),
  StepQuestion(
    id: 's8_q17',
    label: 'Question 17',
    stepNumber: 8,
    category: 'readiness',
    prompt:
        'Rate your overall willingness to move forward with Step 9. Are you willing to make direct amends '
        'wherever possible? What would increase your willingness?',
  ),
  StepQuestion(
    id: 's8_q18',
    label: 'Question 18',
    stepNumber: 8,
    category: 'prayer',
    prompt:
        'Write a prayer asking for willingness and courage to make amends. Ask your Higher Power '
        'to prepare you and the people on your list for this work.',
  ),
];

// CONTINUED IN NEXT FILE DUE TO LENGTH...
// Steps 9-12 will be in the next segment

// =============================================================================
// EXPORT ALL QUESTIONS
// =============================================================================

final Map<int, List<StepQuestion>> allStepQuestions = {
  1: step1Questions,
  2: step2Questions,
  3: step3Questions,
  5: step5Questions,
  6: step6Questions,
  7: step7Questions,
  8: step8Questions,
  // 9-12 in next file
};
