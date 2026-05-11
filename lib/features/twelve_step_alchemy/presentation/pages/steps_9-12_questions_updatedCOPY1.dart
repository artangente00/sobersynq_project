// =============================================================================
// STEPS 9-12: COMPLETE QUESTION SETS
// Final steps of the 12 Step Alchemy journey
// =============================================================================

import 'step_question_model.dart';
import 'steps_1-8_questions_updated.dart'; // Needed for allStepQuestions map at bottom
// =============================================================================
// STEP 9: MADE DIRECT AMENDS (20 questions)
// Theme: Forgiveness & Action
// =============================================================================

final List<StepQuestion> step9Questions = [
  StepQuestion(
    id: 's9_q1',
    label: 'Question 1',
    stepNumber: 9,
    category: 'preparation',
    prompt:
        '''Review your Step 8 list. Who are you ready to make amends to right now?

List everyone you feel prepared to approach. What makes you ready for these specific amends?''',
  ),

  StepQuestion(
    id: 's9_q2',
    label: 'Question 2',
    stepNumber: 9,
    category: 'preparation',
    prompt: '''Who are you NOT ready to make amends to yet?

What fear, resentment, or resistance is blocking you? What would it take to become willing?''',
  ),

  StepQuestion(
    id: 's9_q3',
    label: 'Question 3',
    stepNumber: 9,
    category: 'direct',
    prompt: '''What does "direct amends" mean to you?

How is it different from an apology? What does it require beyond saying "I'm sorry"?''',
  ),

  StepQuestion(
    id: 's9_q4',
    label: 'Question 4',
    stepNumber: 9,
    category: 'direct',
    prompt: '''For each person on your list, write what you will say.

Practice your amends: "I want to make amends for [specific harm]. I [describe what you did]. 
I understand this affected you by [impact]. I am working on [changes you're making]."''',
  ),

  StepQuestion(
    id: 's9_q5',
    label: 'Question 5',
    stepNumber: 9,
    category: 'exceptions',
    prompt: '''Who on your list might be harmed by your direct amends?

People in new relationships who don't know your past, those who have moved on, those where contact 
would be dangerous. Discuss these with your sponsor.''',
  ),

  StepQuestion(
    id: 's9_q6',
    label: 'Question 6',
    stepNumber: 9,
    category: 'exceptions',
    prompt: '''When would making amends "injure them or others"?

Confessing affairs when partner doesn't know, revealing information that would devastate someone, 
amends that would cause legal trouble. What amends should be indirect?''',
  ),

  StepQuestion(
    id: 's9_q7',
    label: 'Question 7',
    stepNumber: 9,
    category: 'financial',
    prompt: '''What financial amends do you need to make?

Debts to repay, stolen money to return, damages to compensate for. Create a specific repayment 
plan for each financial amend.''',
  ),

  StepQuestion(
    id: 's9_q8',
    label: 'Question 8',
    stepNumber: 9,
    category: 'living',
    prompt:
        '''What "living amends" will you make to those you cannot contact or who have died?

How will you live differently? What actions honor the amend even without direct contact? 
What changes in behavior demonstrate your amends?''',
  ),

  StepQuestion(
    id: 's9_q9',
    label: 'Question 9',
    stepNumber: 9,
    category: 'timing',
    prompt: '''Plan the timing and setting for your most important amends.

When will you approach each person? Where? Will you write a letter first, make a phone call, 
meet in person? What preparation is needed?''',
  ),

  StepQuestion(
    id: 's9_q10',
    label: 'Question 10',
    stepNumber: 9,
    category: 'expectations',
    prompt:
        '''What expectations do you have about how people will respond to your amends?

Do you expect forgiveness, acceptance, reconciliation? What if they reject your amends? 
Can you make amends for YOUR peace, not theirs?''',
  ),

  StepQuestion(
    id: 's9_q11',
    label: 'Question 11',
    stepNumber: 9,
    category: 'self',
    prompt: '''What amends do you need to make to yourself?

For harm to your body, missed opportunities, self-betrayal, years lost. How will you make 
amends to yourself through self-care, self-compassion, and changed behavior?''',
  ),

  StepQuestion(
    id: 's9_q12',
    label: 'Question 12',
    stepNumber: 9,
    category: 'children',
    prompt:
        '''If you're a parent: What specific amends do you need to make to your children?

What will you say? What actions will demonstrate your amends? How will you rebuild trust 
without making promises you can't keep?''',
  ),

  StepQuestion(
    id: 's9_q13',
    label: 'Question 13',
    stepNumber: 9,
    category: 'partners',
    prompt:
        '''What amends do you need to make to current or former romantic partners?

For infidelity, lying, neglect, abuse, financial harm. What can be restored? 
What must you accept as permanently damaged?''',
  ),

  StepQuestion(
    id: 's9_q14',
    label: 'Question 14',
    stepNumber: 9,
    category: 'parents',
    prompt: '''What amends do you need to make to your parents?

For worry, financial burden, disrespect, broken trust. What can you say and do to demonstrate 
your changed life?''',
  ),

  StepQuestion(
    id: 's9_q15',
    label: 'Question 15',
    stepNumber: 9,
    category: 'fear',
    prompt: '''What are you most afraid will happen when you make amends?

Rejection, anger, legal consequences, reopening wounds, facing the full weight of your impact. 
How will you proceed despite these fears?''',
  ),

  StepQuestion(
    id: 's9_q16',
    label: 'Question 16',
    stepNumber: 9,
    category: 'tracking',
    prompt: '''Create a tracking system for your amends progress.

For each person: Date attempted, outcome, follow-up needed, amend complete? 
Keep this record for accountability.''',
  ),

  StepQuestion(
    id: 's9_q17',
    label: 'Question 17',
    stepNumber: 9,
    category: 'rejection',
    prompt: '''Describe a time someone rejected or refused your amends attempt.

What happened? How did you handle it? What did you learn? How did you make peace with their response?''',
  ),

  StepQuestion(
    id: 's9_q18',
    label: 'Question 18',
    stepNumber: 9,
    category: 'acceptance',
    prompt: '''Describe a time someone accepted your amends.

What was their response? How did it feel? What changed in the relationship? 
What did this teach you about forgiveness?''',
  ),

  StepQuestion(
    id: 's9_q19',
    label: 'Question 19',
    stepNumber: 9,
    category: 'ongoing',
    prompt: '''Step 9 is ongoing—new harms require new amends.

When you harm someone in recovery, how quickly do you make it right? 
What's your commitment to prompt amends going forward?''',
  ),

  StepQuestion(
    id: 's9_q20',
    label: 'Question 20',
    stepNumber: 9,
    category: 'freedom',
    prompt: '''What has changed in you since beginning to make amends?

How does it feel to clean up your side of the street? What freedom have you found? 
What relationships have healed? What peace has come?''',
  ),
];

// =============================================================================
// STEP 10: CONTINUED PERSONAL INVENTORY (18 questions)
// Theme: Perseverance & Daily Practice
// =============================================================================

final List<StepQuestion> step10Questions = [
  StepQuestion(
    id: 's10_q1',
    label: 'Question 1',
    stepNumber: 10,
    category: 'daily',
    prompt:
        '''What does "continued to take personal inventory" mean in practice?

How often will you do this—daily, nightly, in the moment? What method works for you 
(written journal, mental review, prayer)?''',
  ),

  StepQuestion(
    id: 's10_q2',
    label: 'Question 2',
    stepNumber: 10,
    category: 'daily',
    prompt: '''Create your daily Step 10 practice.

What questions will you ask yourself each night? "Where was I selfish today? Dishonest? 
Resentful? Afraid? Where did I help someone? Where was I at peace?"''',
  ),

  StepQuestion(
    id: 's10_q3',
    label: 'Question 3',
    stepNumber: 10,
    category: 'spot',
    prompt: '''What triggers require a "spot-check inventory" in the moment?

When anger flares, when you feel resentful, when you're people-pleasing, when fear takes over. 
What pause will you practice?''',
  ),

  StepQuestion(
    id: 's10_q4',
    label: 'Question 4',
    stepNumber: 10,
    category: 'prompt',
    prompt: '''Step 10 says "when we were wrong, promptly admitted it."

How quickly do you currently admit when you're wrong? What stops you? 
What would "promptly" look like for you?''',
  ),

  StepQuestion(
    id: 's10_q5',
    label: 'Question 5',
    stepNumber: 10,
    category: 'prompt',
    prompt:
        '''Describe a recent situation where you were wrong but delayed admitting it.

What happened? What was the cost of the delay? What would prompt admission have prevented?''',
  ),

  StepQuestion(
    id: 's10_q6',
    label: 'Question 6',
    stepNumber: 10,
    category: 'resentment',
    prompt: '''When new resentments arise, what's your Step 10 process?

Who/what, what they did, affect on me, my part, my defect. Then: prompt amend or let it go? 
What prayer releases the resentment?''',
  ),

  StepQuestion(
    id: 's10_q7',
    label: 'Question 7',
    stepNumber: 10,
    category: 'fear',
    prompt: '''When fear grips you, what's your Step 10 response?

Name the fear, ask why, identify the defect, pray for removal, take right action. 
What practice counteracts fear?''',
  ),

  StepQuestion(
    id: 's10_q8',
    label: 'Question 8',
    stepNumber: 10,
    category: 'patterns',
    prompt: '''What patterns are you noticing through your continued inventory?

Same defects showing up? Same triggers? Same relationship dynamics? 
What is your inventory revealing about your ongoing work?''',
  ),

  StepQuestion(
    id: 's10_q9',
    label: 'Question 9',
    stepNumber: 10,
    category: 'growth',
    prompt: '''What positive changes are you seeing through Step 10 practice?

Quicker to apologize, less reactive, more self-aware, fewer resentments? 
Celebrate your growth—where are you different than 6 months ago?''',
  ),

  StepQuestion(
    id: 's10_q10',
    label: 'Question 10',
    stepNumber: 10,
    category: 'balance',
    prompt: '''Step 10 includes noting where you were RIGHT, not just wrong.

What good things are you doing daily? Where are you helping? Where are you growing? 
Balance the inventory—don't just focus on defects.''',
  ),

  StepQuestion(
    id: 's10_q11',
    label: 'Question 11',
    stepNumber: 10,
    category: 'triggers',
    prompt:
        '''What people, places, or situations consistently trigger your character defects?

Certain family members, work stress, dating, financial pressure. What's your action plan 
for known triggers?''',
  ),

  StepQuestion(
    id: 's10_q12',
    label: 'Question 12',
    stepNumber: 10,
    category: 'amends',
    prompt:
        '''How are you doing with making prompt amends when you cause new harm?

Same day? Next day? Still delaying? What makes quick amends difficult? 
What makes them easier?''',
  ),

  StepQuestion(
    id: 's10_q13',
    label: 'Question 13',
    stepNumber: 10,
    category: 'honesty',
    prompt:
        '''Where are you still being dishonest with yourself in your inventory?

Minimizing, rationalizing, blaming others. What truth are you avoiding? 
What would complete honesty require?''',
  ),

  StepQuestion(
    id: 's10_q14',
    label: 'Question 14',
    stepNumber: 10,
    category: 'relapse',
    prompt:
        '''If you've relapsed: What did your Step 10 practice look like before relapse?

Had you stopped doing inventory? Stopped making amends? Stopped being honest? 
What warning signs did you miss?''',
  ),

  StepQuestion(
    id: 's10_q15',
    label: 'Question 15',
    stepNumber: 10,
    category: 'spiritual',
    prompt: '''How does Step 10 connect to your spiritual practice?

Is inventory prayer? Meditation? Connection with Higher Power? 
How does daily inventory deepen your spiritual life?''',
  ),

  StepQuestion(
    id: 's10_q16',
    label: 'Question 16',
    stepNumber: 10,
    category: 'sharing',
    prompt: '''Who do you share your Step 10 inventory with?

Sponsor, partner, recovery friend, therapist, God. Who holds you accountable? 
Who hears your truth?''',
  ),

  StepQuestion(
    id: 's10_q17',
    label: 'Question 17',
    stepNumber: 10,
    category: 'resistance',
    prompt: '''When do you resist doing your Step 10 inventory?

After a bad day, when you know you were wrong, when you're avoiding something. 
What makes you skip it? What gets you back on track?''',
  ),

  StepQuestion(
    id: 's10_q18',
    label: 'Question 18',
    stepNumber: 10,
    category: 'commitment',
    prompt: '''What is your commitment to Step 10 as a daily practice?

Will you do written inventory every night? Spot-check throughout the day? 
Prompt amends when wrong? Write your commitment here.''',
  ),
];

// =============================================================================
// STEP 11: PRAYER & MEDITATION (20 questions)
// Theme: Spirituality & Conscious Contact
// =============================================================================

final List<StepQuestion> step11Questions = [
  StepQuestion(
    id: 's11_q1',
    label: 'Question 1',
    stepNumber: 11,
    category: 'practice',
    prompt: '''What does your current prayer practice look like?

How often? What do you pray for? What prayers speak to you? 
Do you feel connected when you pray?''',
  ),

  StepQuestion(
    id: 's11_q2',
    label: 'Question 2',
    stepNumber: 11,
    category: 'practice',
    prompt: '''What does your current meditation practice look like?

How often? What type (mindfulness, guided, breathwork, mantra)? How long? 
What challenges do you face in meditation?''',
  ),

  StepQuestion(
    id: 's11_q3',
    label: 'Question 3',
    stepNumber: 11,
    category: 'morning',
    prompt: '''What is your morning spiritual practice?

Prayer, meditation, reading, journaling, gratitude. What sets your spiritual tone for the day? 
If you don't have one, what would you like it to be?''',
  ),

  StepQuestion(
    id: 's11_q4',
    label: 'Question 4',
    stepNumber: 11,
    category: 'evening',
    prompt: '''What is your evening spiritual practice?

Step 10 review, gratitude, prayer, reading. How do you end your day in conscious contact? 
What helps you release the day?''',
  ),

  StepQuestion(
    id: 's11_q5',
    label: 'Question 5',
    stepNumber: 11,
    category: 'knowledge',
    prompt: '''Step 11 says we seek "knowledge of His will for us."

How do you discern God's will vs. your own will? What does God's will feel like? 
How do you know when you're aligned?''',
  ),

  StepQuestion(
    id: 's11_q6',
    label: 'Question 6',
    stepNumber: 11,
    category: 'power',
    prompt: '''Step 11 says we seek "the power to carry that out."

When have you known God's will but lacked power to follow it? 
How do you ask for and receive power from your Higher Power?''',
  ),

  StepQuestion(
    id: 's11_q7',
    label: 'Question 7',
    stepNumber: 11,
    category: 'conscious',
    prompt: '''What does "conscious contact" with your Higher Power feel like?

Describe moments when you felt truly connected. What created that connection? 
How can you cultivate it daily?''',
  ),

  StepQuestion(
    id: 's11_q8',
    label: 'Question 8',
    stepNumber: 11,
    category: 'improve',
    prompt:
        '''Step 11 says "sought through prayer and meditation to IMPROVE our conscious contact."

What does improvement look like? Deeper prayer, longer meditation, more consistent practice? 
What's your next growth edge spiritually?''',
  ),

  StepQuestion(
    id: 's11_q9',
    label: 'Question 9',
    stepNumber: 11,
    category: 'obstacles',
    prompt: '''What obstacles block your spiritual practice?

Time, resistance, doubt, distraction, not knowing how. What gets in the way? 
What would overcome these obstacles?''',
  ),

  StepQuestion(
    id: 's11_q10',
    label: 'Question 10',
    stepNumber: 11,
    category: 'methods',
    prompt:
        '''Beyond traditional prayer and meditation, how else do you connect with your Higher Power?

Nature, music, service, creativity, movement, fellowship. What are your spiritual practices?''',
  ),

  StepQuestion(
    id: 's11_q11',
    label: 'Question 11',
    stepNumber: 11,
    category: 'specific',
    prompt: '''What specific prayers work for you?

Third Step Prayer, Seventh Step Prayer, Serenity Prayer, prayers you've written. 
What words connect you to your Higher Power?''',
  ),

  StepQuestion(
    id: 's11_q12',
    label: 'Question 12',
    stepNumber: 11,
    category: 'listening',
    prompt: '''How do you listen for God's voice?

In silence, through people, in coincidence, in meditation, through intuition. 
How does your Higher Power communicate with you?''',
  ),

  StepQuestion(
    id: 's11_q13',
    label: 'Question 13',
    stepNumber: 11,
    category: 'gratitude',
    prompt: '''How is gratitude part of your spiritual practice?

Daily gratitude list, thank you prayers, recognition of blessings. 
How does gratitude connect you to your Higher Power?''',
  ),

  StepQuestion(
    id: 's11_q14',
    label: 'Question 14',
    stepNumber: 11,
    category: 'reading',
    prompt: '''What spiritual reading feeds your practice?

AA literature, sacred texts, spiritual books, recovery readings. 
What do you read that connects you to something larger?''',
  ),

  StepQuestion(
    id: 's11_q15',
    label: 'Question 15',
    stepNumber: 11,
    category: 'guidance',
    prompt: '''When you face a decision, how do you seek spiritual guidance?

Prayer for clarity, meditation on the question, talking to your sponsor, waiting for peace. 
What's your process for spiritual decision-making?''',
  ),

  StepQuestion(
    id: 's11_q16',
    label: 'Question 16',
    stepNumber: 11,
    category: 'dry',
    prompt: '''What do you do during spiritually dry periods?

When prayer feels empty, meditation feels impossible, God feels absent. 
How do you maintain practice when you don't feel connected?''',
  ),

  StepQuestion(
    id: 's11_q17',
    label: 'Question 17',
    stepNumber: 11,
    category: 'community',
    prompt: '''How does spiritual community support your practice?

Meetings, church/temple/mosque, meditation groups, recovery fellowship. 
Where do you practice with others?''',
  ),

  StepQuestion(
    id: 's11_q18',
    label: 'Question 18',
    stepNumber: 11,
    category: 'evolution',
    prompt: '''How has your spiritual practice evolved since you got sober?

What worked early on? What works now? What's changed? What's deepened? 
Where is your practice going?''',
  ),

  StepQuestion(
    id: 's11_q19',
    label: 'Question 19',
    stepNumber: 11,
    category: 'relapse',
    prompt:
        '''If you've relapsed: What happened to your Step 11 practice before relapse?

Stopped praying, stopped meditating, lost conscious contact. 
What was the first spiritual practice to go?''',
  ),

  StepQuestion(
    id: 's11_q20',
    label: 'Question 20',
    stepNumber: 11,
    category: 'commitment',
    prompt: '''What is your commitment to daily prayer and meditation?

What practice will you do every morning? Every night? Throughout the day? 
Write your Step 11 commitment here.''',
  ),
];

// =============================================================================
// STEP 12: SPIRITUAL AWAKENING & SERVICE (25 questions)
// Theme: Service & Awakening
// =============================================================================

final List<StepQuestion> step12Questions = [
  StepQuestion(
    id: 's12_q1',
    label: 'Question 1',
    stepNumber: 12,
    category: 'awakening',
    prompt:
        '''Step 12 says "Having had a spiritual awakening as the result of these steps..."

Have you had a spiritual awakening? Sudden or gradual? How are you different now 
than when you started the steps?''',
  ),

  StepQuestion(
    id: 's12_q2',
    label: 'Question 2',
    stepNumber: 12,
    category: 'awakening',
    prompt: '''What does "spiritual awakening" mean to you?

Is it a dramatic moment or a slow transformation? How do you know you've had one? 
What's changed in how you see yourself, others, and the world?''',
  ),

  StepQuestion(
    id: 's12_q3',
    label: 'Question 3',
    stepNumber: 12,
    category: 'transformation',
    prompt: '''Compare who you were before the steps to who you are now.

Beliefs, behaviors, relationships, emotional life, spiritual life. 
What has fundamentally changed?''',
  ),

  StepQuestion(
    id: 's12_q4',
    label: 'Question 4',
    stepNumber: 12,
    category: 'transformation',
    prompt: '''What miracles have occurred in your recovery?

Relationships healed, opportunities appeared, freedom from obsession, peace found. 
What would have been impossible without this spiritual transformation?''',
  ),

  StepQuestion(
    id: 's12_q5',
    label: 'Question 5',
    stepNumber: 12,
    category: 'message',
    prompt: '''What is YOUR message of recovery?

Not AA's message, not your sponsor's—yours. What do you know now that you didn't know before? 
What truth have you discovered? What hope can you offer?''',
  ),

  StepQuestion(
    id: 's12_q6',
    label: 'Question 6',
    stepNumber: 12,
    category: 'message',
    prompt: '''Step 12 says we "tried to carry this message to addicts."

Who are you carrying the message to? How? Through sponsorship, service, 
speaking, living example? What's your role in recovery?''',
  ),

  StepQuestion(
    id: 's12_q7',
    label: 'Question 7',
    stepNumber: 12,
    category: 'service',
    prompt: '''What service are you currently doing in recovery?

Sponsoring, commitments, service positions, helping newcomers, setting up meetings. 
How are you giving back what was freely given to you?''',
  ),

  StepQuestion(
    id: 's12_q8',
    label: 'Question 8',
    stepNumber: 12,
    category: 'service',
    prompt: '''If you're not currently serving: What's stopping you?

Fear, feeling unqualified, time, selfishness. What would it take to begin serving? 
What service calls to you?''',
  ),

  StepQuestion(
    id: 's12_q9',
    label: 'Question 9',
    stepNumber: 12,
    category: 'sponsorship',
    prompt: '''Are you sponsoring anyone?

If yes: What are you learning? What challenges arise? How does it strengthen your recovery?
If no: What's preventing you from sponsoring?''',
  ),

  StepQuestion(
    id: 's12_q10',
    label: 'Question 10',
    stepNumber: 12,
    category: 'sponsorship',
    prompt: '''What kind of sponsor do you want to be (or are you)?

What do you offer your sponsees? What approach do you take? 
What do you wish your sponsor had done that you'll do differently?''',
  ),

  StepQuestion(
    id: 's12_q11',
    label: 'Question 11',
    stepNumber: 12,
    category: 'principles',
    prompt: '''Step 12 says "practice these principles in all our affairs."

Which principles? Honesty, humility, service, surrender, responsibility, forgiveness. 
How do you practice these outside of recovery settings?''',
  ),

  StepQuestion(
    id: 's12_q12',
    label: 'Question 12',
    stepNumber: 12,
    category: 'principles',
    prompt: '''Where are you NOT practicing these principles?

At work, with family, in romantic relationships, with money, in traffic. 
Where is your recovery not showing up? What needs to change?''',
  ),

  StepQuestion(
    id: 's12_q13',
    label: 'Question 13',
    stepNumber: 12,
    category: 'work',
    prompt: '''How do you practice recovery principles at work?

Honesty in business dealings, service to colleagues, humility with authority, 
integrity with responsibilities. What does sober work look like?''',
  ),

  StepQuestion(
    id: 's12_q14',
    label: 'Question 14',
    stepNumber: 12,
    category: 'relationships',
    prompt:
        '''How do you practice recovery principles in intimate relationships?

Honesty, making amends promptly, selflessness, boundaries, accountability. 
What does sober intimacy look like?''',
  ),

  StepQuestion(
    id: 's12_q15',
    label: 'Question 15',
    stepNumber: 12,
    category: 'parenting',
    prompt:
        '''If you're a parent: How do you practice recovery principles with your children?

Admitting when you're wrong, modeling recovery, age-appropriate honesty, 
showing them spiritual practice. What does sober parenting look like?''',
  ),

  StepQuestion(
    id: 's12_q16',
    label: 'Question 16',
    stepNumber: 12,
    category: 'legacy',
    prompt: '''What legacy do you want to leave in recovery?

What impact do you want to have? Who do you want to become known as? 
What do you want said about your recovery when you're gone?''',
  ),

  StepQuestion(
    id: 's12_q17',
    label: 'Question 17',
    stepNumber: 12,
    category: 'gratitude',
    prompt: '''List everything you're grateful for in recovery.

Sobriety, relationships, health, opportunities, spiritual awakening, the steps, 
your sponsor, this program. What has recovery given you?''',
  ),

  StepQuestion(
    id: 's12_q18',
    label: 'Question 18',
    stepNumber: 12,
    category: 'barriers',
    prompt: '''What barriers prevent you from fully living Step 12?

Self-centeredness, fear, laziness, feeling unqualified, not feeling spiritual enough. 
What stops you from carrying the message fully?''',
  ),

  StepQuestion(
    id: 's12_q19',
    label: 'Question 19',
    stepNumber: 12,
    category: 'newcomer',
    prompt: '''When you see a newcomer struggling, what do you do?

Reach out, share your story, offer your number, invite them to coffee, sponsor them. 
How actively do you carry the message?''',
  ),

  StepQuestion(
    id: 's12_q20',
    label: 'Question 20',
    stepNumber: 12,
    category: 'maintenance',
    prompt: '''How do you maintain your spiritual condition?

Continuing all 12 steps daily, prayer and meditation, service, sponsorship, meetings, 
honesty. What's your maintenance program?''',
  ),

  StepQuestion(
    id: 's12_q21',
    label: 'Question 21',
    stepNumber: 12,
    category: 'relapse',
    prompt:
        '''If you've relapsed: What happened to your Step 12 practice before relapse?

Stopped serving, stopped sponsoring, stopped carrying the message, isolated from fellowship. 
What was the first thing to go?''',
  ),

  StepQuestion(
    id: 's12_q22',
    label: 'Question 22',
    stepNumber: 12,
    category: 'purpose',
    prompt: '''How has recovery given you purpose?

What do you do now that matters? Who do you help? What meaning have you found? 
How has serving others fulfilled you?''',
  ),

  StepQuestion(
    id: 's12_q23',
    label: 'Question 23',
    stepNumber: 12,
    category: 'vision',
    prompt: '''What's your vision for your recovery 5 years from now?

Who will you be? Who will you be helping? What service will you be doing? 
How deep will your spiritual life be? Dream big.''',
  ),

  StepQuestion(
    id: 's12_q24',
    label: 'Question 24',
    stepNumber: 12,
    category: 'commitment',
    prompt: '''What is your commitment to living Step 12?

How will you serve? Who will you sponsor? Where will you practice these principles? 
How will you carry the message?''',
  ),

  StepQuestion(
    id: 's12_q25',
    label: 'Question 25',
    stepNumber: 12,
    category: 'celebration',
    prompt: '''You've completed all 12 steps. Celebrate this moment.

What has this journey meant to you? What are you most proud of? 
What's been the hardest part? What's been the most beautiful?

You are a miracle. The steps work. You are proof. Now go carry that message.''',
  ),
];

// =============================================================================
// EXPORT ALL QUESTIONS (from previous file + these)
// =============================================================================

final Map<int, List<StepQuestion>> allStepQuestions = {
  1: step1Questions, // 20 questions - Powerlessness
  2: step2Questions, // 20 questions - Hope
  3: step3Questions, // 20 questions - Faith
  // 4: Step 4 is separate (173 questions across 3 sections)
  5: step5Questions, // 15 questions - Integrity
  6: step6Questions, // 15 questions - Willingness
  7: step7Questions, // 12 questions - Humility
  8: step8Questions, // 18 questions - Discipline
  9: step9Questions, // 20 questions - Forgiveness
  10: step10Questions, // 18 questions - Perseverance
  11: step11Questions, // 20 questions - Spirituality
  12: step12Questions, // 25 questions - Service
};

// TOTAL QUESTIONS:
// Steps 1-3: 60
// Step 4: 173
// Steps 5-12: 143
// GRAND TOTAL: 376 QUESTIONS

/*
====================================
COMPLETE 12 STEP ALCHEMY QUESTION SET
====================================

This represents the most comprehensive digital 12-step program ever created.

BREAKDOWN BY STEP:
- Step 1 (Powerlessness): 20 questions
- Step 2 (Hope): 20 questions
- Step 3 (Faith): 20 questions
- Step 4 (Courage): 173 questions + 4 worksheets
- Step 5 (Integrity): 15 questions
- Step 6 (Willingness): 15 questions
- Step 7 (Humility): 12 questions
- Step 8 (Discipline): 18 questions
- Step 9 (Forgiveness): 20 questions
- Step 10 (Perseverance): 18 questions
- Step 11 (Spirituality): 20 questions
- Step 12 (Service): 25 questions

TOTAL: 376 transformative questions

Each question is designed to:
1. Trigger deep self-reflection
2. Uncover patterns and defects
3. Build self-awareness
4. Create accountability
5. Foster spiritual growth
6. Support lasting recovery

This is revolutionary recovery work.
This is SOBERSYNQ.
This changes lives.
*/
