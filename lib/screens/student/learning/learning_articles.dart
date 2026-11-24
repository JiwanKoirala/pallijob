import 'learning_article.dart';

const _laborAct = LearningSource(
  'Korean Law Information Center: Labor Standards Act',
  'https://www.law.go.kr/LSW/lsInfoP.do?ancYnChk=0&efYd=20261008&lsiSeq=285279',
);
const _moel = LearningSource(
  'Ministry of Employment and Labor: Labor Standards',
  'https://www.moel.go.kr/english/policy/laborStandards.do',
);
const _safety = LearningSource(
  'Ministry of Employment and Labor: Occupational Safety and Health',
  'https://www.moel.go.kr/english/policy/occupational.do',
);
const _seoul = LearningSource(
  'Seoul Foreign Portal: Labor Rights Protection',
  'https://global.seoul.go.kr/hmpg/finf/empl/lbrp/contPageDetail.do?conts_no=3FE93823837543D6B3AE6DF096C4EF19&lang=en',
);
const _study = LearningSource(
  'Study in Korea: Employment System for Foreigners',
  'https://www.studyinkorea.go.kr/ko/work/aboutForeignerEmploymentSystem.do?tab=part-time',
);
const _hiKorea = LearningSource(
  'HiKorea: Official immigration services',
  'https://www.hikorea.go.kr/',
);
const _rightsReviewed = 'November 24, 2026';

const learningArticles = <LearningArticle>[
  LearningArticle(
    id: "greetings-bowing",
    category: LearningCategory.manners,
    title: "Greetings, bowing, and first impressions",
    summary: "Start a shift or interview with a greeting that fits the moment.",
    readingMinutes: 2,
    sections: [
      LearningSection("A simple first greeting", [
        "On your first day, greet the person who meets you before explaining why you are there. Say hello, give the name you used on your application, and mention your interview or shift. Speak clearly enough to be heard. A small nod can accompany a greeting if it feels natural and you have room. If you are carrying dishes, handling equipment, or helping a customer, finish the immediate task safely before making a gesture.",
      ]),
      LearningSection("Observe what fits your workplace", [
        "A small shop, a busy kitchen, and an office may greet people differently. Notice how coworkers arrive and leave, and ask a teammate if there is a usual greeting on shift. You can start politely and adapt as you learn. Focus on acknowledging people and giving them useful information. During a rush, a quick hello can be enough; introduce yourself properly later when someone has time to listen.",
      ]),
      LearningSection("Make the handoff easy", [
        "Think through what the person at the entrance needs to know. If they are serving customers, wait somewhere you will not block the queue. If you are expected in a staff area, ask where to go before walking in. On later shifts, greet the team and ask what needs attention first. At the end of a shift, let the person taking over know that you are leaving and mention anything they still need to check.",
        "If you forget a greeting, simply greet the person when you next speak to them. For practice, say your introduction once at normal volume and once over background noise. Keep the key words, your name and reason for being there, easy to hear.",
      ]),
    ],
    takeaways: [
      "Keep your introduction to a greeting, your name, and the reason you are there.",
      "During a busy service, greet briefly and save questions for a quieter moment.",
      "Ask where to wait instead of entering an unfamiliar staff area.",
    ],
    phrases: [
      LearningPhrase(
        "안녕하세요. 오늘 면접 보러 왔습니다.",
        "Hello. I’m here for an interview today.",
      ),
      LearningPhrase("처음 뵙겠습니다.", "Nice to meet you."),
    ],
  ),
  LearningArticle(
    id: "polite-korean",
    category: LearningCategory.manners,
    title: "Polite Korean and honorifics",
    summary: "Use practical polite endings without memorizing every honorific.",
    readingMinutes: 2,
    sections: [
      LearningSection("Start with expressions you know", [
        "For a new workplace, learn a few complete phrases you can say confidently. Phrases ending in 요 are useful for many routine exchanges. More formal endings such as 습니다 may feel appropriate in introductions or when reporting to a supervisor. You do not need to switch styles in the middle of a sentence to sound professional. Use the form you can say clearly, and listen to how the people around you speak.",
      ]),
      LearningSection("Make a request clear", [
        "You can make a request by giving the context first. If you need the location of an item, say its name and ask where it is kept. If you missed a shift instruction, ask for the part you missed. A polite ending does not explain what you need by itself. An accurate item name or a time makes the request easier to answer. Keep a short list of workplace terms that you hear often.",
      ]),
      LearningSection("What if people speak casually to you?", [
        "Coworkers may use different levels of formality with each other, especially when they have worked together for a long time. You can continue to speak politely while you learn what your team prefers. If you are unsure whether something was a request or a suggestion, repeat what you understood and ask. Treat direct feedback as information about a task when appropriate, and seek support if the language becomes abusive or intimidating.",
        "Try writing one question in two forms, a familiar polite version and the more formal version you hear from your supervisor. Compare them with a fluent speaker if you can. Keep the simpler version available for moments when you need an answer quickly.",
      ]),
    ],
    takeaways: [
      "Practice a full request and a full thank-you so you can use them under pressure.",
      "Ask a coworker to model one phrase you hear during every shift.",
      "Repeat the detail that matters, such as a table number or a deadline.",
    ],
    phrases: [
      LearningPhrase("다시 한번 말씀해 주세요.", "Please say that one more time."),
      LearningPhrase("도와주셔서 감사합니다.", "Thank you for helping me."),
    ],
  ),
  LearningArticle(
    id: "titles-at-work",
    category: LearningCategory.manners,
    title: "Addressing managers and coworkers",
    summary: "Learn what to call people on your team and who to ask for help.",
    readingMinutes: 2,
    sections: [
      LearningSection("Ask about the team’s preferred titles", [
        "When you meet a supervisor, listen for how they introduce themselves and how coworkers refer to them. A shop manager may be called 점장님, and a business owner may be called 사장님. Some teams prefer names, job titles, or another form of address. Ask what people prefer instead of inferring someone’s position or age from appearance. If you need their attention before you know their title, a polite excuse me is a practical way to begin.",
      ]),
      LearningSection("Know who handles each question", [
        "The person supervising day-to-day tasks may be different from the person who confirms shifts or resolves pay questions. On your first shift, ask who to approach for equipment training, schedule changes, and problems. If you are directed to a different person, confirm their preferred title and the best way to reach them. This keeps questions from going unanswered because they were sent to the wrong person.",
      ]),
      LearningSection("Keep group communication professional", [
        "In a team chat, include a greeting when appropriate and identify the shift or task so people can respond without searching for context. Avoid tagging a large group for a private scheduling or pay issue. Check whether a question belongs in a shared handoff or in a direct message. When someone corrects your choice of title, acknowledge the preference and use it next time. If you mispronounce a name, politely ask how to say it.",
        "A supervisor's title may sound different in conversation and in writing. If a colleague introduces you to someone using a new title, check whom it refers to before using it. This matters most in a busy team with several people in similar roles.",
      ]),
    ],
    takeaways: [
      "Ask who handles decisions when the manager is away.",
      "Write preferred work titles in a personal vocabulary list without collecting contact details.",
      "Use the person’s role only after you know what their role is.",
    ],
    phrases: [
      LearningPhrase("어떻게 불러 드리면 될까요?", "What should I call you?"),
      LearningPhrase("이 일은 누구에게 여쭤보면 될까요?", "Who should I ask about this?"),
    ],
  ),
  LearningArticle(
    id: "customer-respect",
    category: LearningCategory.manners,
    title: "Respectful customer interactions",
    summary:
        "Stay clear and courteous while protecting your safety and boundaries.",
    readingMinutes: 2,
    sections: [
      LearningSection("Acknowledge the customer", [
        "Start by listening and checking what the customer needs. If the shop is busy, let them know you will help when you finish the current task. Repeat an important item, size, or table number. This helps when a room is noisy or when your Korean vocabulary is still growing. Follow the shop’s greeting style once you know it, and choose words you can pronounce reliably.",
      ]),
      LearningSection("Give accurate information", [
        "A customer may ask about a price, an ingredient, a refund, or a wait time. Tell them what you can confirm. If you need to ask a colleague, let the customer know you are checking and return with the answer. Do not guess ingredients or promise a refund before you know the policy. If a complaint needs a manager, pass along the facts and the customer’s request without adding assumptions about their intentions.",
      ]),
      LearningSection("Set a boundary when needed", [
        "Courtesy does not require accepting insults, intimidation, or unwanted contact. Ask your supervisor how staff should get support during a difficult interaction. If you feel unsafe, prioritize getting away from the situation and reaching someone who can help. A difficult encounter does not need to be resolved by the newest person on shift. When the situation is calm, make a factual note if it is safe and the workplace has a reporting process.",
        "A useful practice exercise is to listen to a request, summarize it in a single sentence, and say who will follow up. Try it once for a missing item and once for a price question. Both situations call for a different person or record.",
      ]),
    ],
    takeaways: [
      "Learn which coworker can approve refunds or handle complaints.",
      "Give an estimate only after checking it with the responsible team.",
      "Practice a short line for asking a customer to wait while you check.",
    ],
    phrases: [
      LearningPhrase(
        "잠시만 기다려 주세요. 확인해 보겠습니다.",
        "Please wait a moment. I’ll check.",
      ),
      LearningPhrase("담당자를 불러 드리겠습니다.", "I’ll get the person in charge."),
    ],
  ),
  LearningArticle(
    id: "preparing-for-shifts",
    category: LearningCategory.culture,
    title: "Punctuality and preparing for shifts",
    summary: "Confirm what being ready means before your first shift.",
    readingMinutes: 2,
    sections: [
      LearningSection("Plan your arrival", [
        "Check the address, staff entrance, shift time, and travel route. If a building has several businesses or similar shop names, confirm the branch before leaving. Give yourself time for delays and try the route once if it is unfamiliar. Ask where to leave your belongings and what clothing or equipment is expected. For early openings or late closings, also consider how you will get home safely.",
      ]),
      LearningSection("Clarify what counts as preparation", [
        "Ask whether you are expected to change into a uniform, open a register, do a briefing, or prepare a station at the beginning of a shift. Confirm when to record your start time and how required preparation is recorded. A request to do duties before the scheduled start deserves a clear discussion about time and pay. Keep preparation instructions somewhere you can reference rather than assuming the previous workplace handled things the same way.",
      ]),
      LearningSection("If you might be late", [
        "When you know there is a problem, contact the designated person with the shift time and your best estimate of when you can arrive. Update them if that estimate changes. Say what you know and avoid promises you cannot keep. Once you arrive, ask what the team needs first rather than starting your usual tasks automatically; a coworker may already have covered something on your list. Later, review what caused the delay and plan an alternative if it could recur.",
        "Before agreeing to a regular schedule, test whether it fits your class timetable and the route home. A bus that works in the afternoon may be less useful at closing. Give the scheduler an availability range you can realistically keep each week.",
      ]),
    ],
    takeaways: [
      "Save the branch location and staff entrance directions before your first shift.",
      "Ask how required setup and closing tasks are recorded.",
      "Give an updated arrival estimate if your first estimate changes.",
    ],
    phrases: [
      LearningPhrase("출근 시간은 몇 시인가요?", "What time should I start work?"),
      LearningPhrase("도착이 조금 늦을 것 같습니다.", "I think I’ll arrive a little late."),
    ],
  ),
  LearningArticle(
    id: "teamwork-instructions",
    category: LearningCategory.culture,
    title: "Teamwork and following instructions",
    summary:
        "Confirm priorities, repeat key details, and hand off unfinished work.",
    readingMinutes: 2,
    sections: [
      LearningSection("Learn the workflow", [
        "A shift often has jobs that depend on each other. Washing the right dishes first can help a kitchen send orders out, while clearing a table helps the person seating guests. Ask where your task fits and what should happen next. If two people ask you to do different things, ask the person coordinating the shift which takes priority. This avoids quietly delaying a task someone else is waiting on.",
      ]),
      LearningSection("Confirm the instruction", [
        "Before starting, repeat the outcome, the quantity, and any important exception in your own words. If someone points to a tool or shelf and you cannot identify it, ask them to show you. For unfamiliar equipment, request a demonstration and then describe the steps you understood. There is no benefit in pretending to understand an instruction that could affect safety or product quality. Write a quick reminder if your team allows notes at the work station.",
      ]),
      LearningSection("Close the loop", [
        "When you finish, tell the person who assigned the work if they are waiting for it. If you have to stop midway, explain what is complete, what remains, and where the materials are. Say if something should be held for a safety check. A reliable handoff makes it easier for someone else to take over without guessing what you did. When you have spare capacity, ask whether another station needs help and confirm how it handles its tasks.",
        "For example, if you hear that the kitchen needs plates and the dining room needs glasses, check what's needed immediately. Ask someone to tell the other station when its items will arrive. That short exchange gives both teams a realistic plan.",
      ]),
    ],
    takeaways: [
      "Ask for the priority if you receive competing instructions.",
      "Repeat quantities and locations before starting a task you have not done before.",
      "Pass on unfinished work to a specific coworker or supervisor.",
    ],
    phrases: [
      LearningPhrase("어떤 일부터 하면 될까요?", "Which task should I do first?"),
      LearningPhrase(
        "여기까지 했고, 이 부분이 남아 있습니다.",
        "I’ve finished up to here, and this part remains.",
      ),
    ],
  ),
  LearningArticle(
    id: "reporting-mistakes",
    category: LearningCategory.culture,
    title: "Asking for help and reporting mistakes",
    summary: "Report what happened early and help the right person respond.",
    readingMinutes: 2,
    sections: [
      LearningSection("Say what happened", [
        "If you notice a mistake, give the location, item or order, and what changed. For example, say that an order was labeled with the wrong table and that it is still at the counter. This gives the person in charge something they can act on. If you are unsure whether something is wrong, explain what you observed and ask for a check. Avoid guessing who caused a problem while everyone is still trying to understand it.",
      ]),
      LearningSection("Reduce immediate risk", [
        "If a spill, sharp object, damaged tool, or possible allergen mistake could hurt someone, keep others away when you can do so safely. Tell the coworker responsible and follow the workplace response procedure. Wait for training before trying to fix unfamiliar equipment. If a customer might be affected, ask the designated person how to communicate while you investigate. Promise only what you know can be done.",
      ]),
      LearningSection("Learn from it after the rush", [
        "Once the problem is contained, ask what would prevent it next time. A clearer label, a repeat-back of the order number, or a final check before handing something over can help. Think of one specific habit to try during your next shift. If the response to a mistake involves insults, threats, or pressure to conceal a safety issue, you can seek support rather than handling it alone. A useful correction tells you what to change and gives you a way to do it.",
        "If a teammate spots something you missed, thank them for pointing it out and ask whether they have already notified anyone. A missing note in a handoff can make two people try to fix the same issue. Confirm who will take the next step.",
      ]),
    ],
    takeaways: [
      "Report an urgent safety problem before trying to solve it on your own.",
      "Describe the facts you can verify and the action you already took.",
      "Ask for one clear preventive step at the end of the discussion.",
    ],
    phrases: [
      LearningPhrase(
        "제가 주문 번호를 잘못 적었습니다.",
        "I wrote down the wrong order number.",
      ),
      LearningPhrase("어떻게 처리하면 될까요?", "How should I handle this?"),
    ],
  ),
  LearningArticle(
    id: "shift-communication",
    category: LearningCategory.culture,
    title: "Shift changes and workplace communication",
    summary:
        "Request changes early, get confirmation, and keep handoffs clear.",
    readingMinutes: 2,
    sections: [
      LearningSection("Ask with the details", [
        "If a class, exam, or appointment conflicts with your shift, contact the person who manages the schedule as soon as you know. Name the date, scheduled hours, and the part you cannot work. If you can offer an alternative time, say exactly what it is. Use the shop’s agreed channel and check whether a swap needs approval before contacting coworkers to arrange it. Keep availability realistic, especially when university schedules change.",
      ]),
      LearningSection("Wait for a clear confirmation", [
        "A message that a coworker can cover you may be only one part of the process. Check that the manager has approved the change and that the roster reflects the new time. Ask what to do if you have not heard back by a certain point. If the employer asks you to extend a shift, clarify the new end time and check it against your actual availability and any verified work conditions before agreeing.",
      ]),
      LearningSection("Plan the shift handoff", [
        "Make sure the person taking over knows what is pending: a delivery that has not arrived, a customer waiting for a callback, or a station that still needs cleaning. Report any safety issue separately so it is noticed. Keep customer and employee details in approved workplace channels. When keeping your own schedule or hours record, note dates and times and leave out private customer information. A short, reliable record helps you explain a discrepancy later.",
        "If you send a shift request in Korean, write the date and time as separate details so a recipient can scan them. Read the reply carefully to distinguish an acknowledgement from an approval. If you only receive a reaction, ask whether the change is confirmed.",
      ]),
    ],
    takeaways: [
      "State the date and start and end times when requesting a change.",
      "Ask who approves swaps and where to confirm the updated roster.",
      "Pass on unfinished duties before leaving the shift.",
    ],
    phrases: [
      LearningPhrase("이 근무 시간을 바꿀 수 있을까요?", "Could I change this shift time?"),
      LearningPhrase(
        "변경된 근무표를 확인해 주실 수 있나요?",
        "Could you check the updated roster?",
      ),
    ],
  ),
  LearningArticle(
    id: "restaurant-dishwashing",
    category: LearningCategory.essentials,
    title: "Restaurant and dishwashing basics",
    summary:
        "Learn the dish area, the clean return path, and how to manage a rush.",
    readingMinutes: 2,
    sections: [
      LearningSection("Learn the station layout", [
        "Ask someone to show you where dirty dishes arrive, how each type of item is washed, where clean items dry, and where they are returned. Check how the kitchen separates utensils, glass, and sharp tools. Different equipment and materials may need different handling, so follow the instructions for your station rather than assuming every pan or tray goes into the same machine. Ask which items should always be washed by hand.",
      ]),
      LearningSection("Keep the process flowing", [
        "During a rush, find out what the kitchen needs first instead of guessing from the size of the pile. Keep used dishes out of the clean area and return finished items to their proper locations. If a stack becomes unstable, lower or split it before moving it. Tell someone if a plate breaks or if a sharp object is mixed into a tub. Follow the kitchen’s procedure for collecting broken items, and alert coworkers if the floor is slippery.",
      ]),
      LearningSection("Leave a usable station", [
        "Before you finish, confirm what needs cleaning, restocking, or switching off. Tell the person taking over if a machine sounds unusual or if a cleaning product is running low. Learn the correct way to remove waste and where the workplace keeps gloves or other protective equipment. Ask for a demonstration before using chemical products or operating a machine on your own. Your goal is to hand over a station someone else can use safely, with the clean items where the team expects them.",
        "In your first week, ask what a clean station should look like after service. Looking at a completed setup once can answer several questions at once, including where drying racks go and which supplies the next shift needs within reach.",
      ]),
    ],
    takeaways: [
      "Ask which dishes are needed first during a rush.",
      "Learn where knives and broken glass are handled before starting.",
      "Tell the next shift what is still waiting or out of service.",
    ],
    phrases: [
      LearningPhrase("이 그릇은 어디에 두면 될까요?", "Where should I put these dishes?"),
      LearningPhrase(
        "바닥에 물이 있어서 미끄럽습니다.",
        "There is water on the floor, so it is slippery.",
      ),
    ],
  ),
  LearningArticle(
    id: "convenience-service",
    category: LearningCategory.essentials,
    title: "Convenience-store customer service",
    summary: "Handle checkout, shelf questions, and shift handoffs carefully.",
    readingMinutes: 2,
    sections: [
      LearningSection("Learn the register slowly", [
        "Ask a trained coworker to show you a normal sale, a cancellation, and how to ask for help when the register displays an error. Before you complete a transaction, confirm the item count and payment method if something is unclear. If a shelf label and register price differ, check the product and ask the appropriate person how to proceed. Follow the store’s procedures for restricted items and identity checks; ask for training before handling those transactions alone.",
      ]),
      LearningSection("Make shelf work useful", [
        "Learn a few landmarks in the shop so you can help customers locate items. If you do not recognize a product name, ask for the category or packaging and look it up with a coworker. When stocking, confirm the shelf location, price label, and any store-specific date checks. Keep the walkway clear and alert others before moving a large box through a busy aisle. When both stocking and checkout need attention, ask which task should take priority.",
      ]),
      LearningSection("Hand off the issues that remain", [
        "Before leaving, tell the next worker about unfinished tasks, a product that was set aside, or an equipment problem. Follow the shop’s rules for register checks and keep sensitive details in its approved systems. If a customer wants a return, listen, ask for the relevant receipt or order details, and check the store policy. Escalate a serious conflict to a supervisor rather than making promises about what the shop will do.",
        "Practice two ways to explain a short delay: one for checking a price and another for getting a coworker to the register. Keep both short. Customers usually need to know what will happen next while you look into the question.",
      ]),
    ],
    takeaways: [
      "Practice a normal transaction and a cancellation with a trained coworker.",
      "Check the product and promotion details before explaining a price.",
      "Include outstanding stock and equipment issues in the handoff.",
    ],
    phrases: [
      LearningPhrase("영수증 필요하세요?", "Do you need a receipt?"),
      LearningPhrase("가격을 확인해 보겠습니다.", "I’ll check the price."),
    ],
  ),
  LearningArticle(
    id: "cafe-kitchen-hygiene",
    category: LearningCategory.essentials,
    title: "Cafe and kitchen hygiene",
    summary: "Build habits for clean stations, safe handoffs, and allergy questions.",
    readingMinutes: 2,
    sections: [
      LearningSection("Learn the cleaning workflow", [
        "Ask where to wash your hands, which work surfaces are used for food, and how tools are cleaned and stored. Find out when to change gloves if the workplace uses them, and how often the station is reset. Workplaces use different procedures for equipment and ingredients. Ask someone to show you the written checklist or walk you through one example during a quieter moment. Keep cleaning products where the team expects them and follow the labels.",
      ]),
      LearningSection("Keep ingredients and tools organized", [
        "Label or store ingredients using the system your team teaches you. When moving between tasks, clarify which tools are shared and which are kept separate. If you cannot identify an ingredient, stop and check before using it. Use the same care when orders request a substitution or mention an allergy. Check the recipe and preparation with the responsible colleague, and explain what the kitchen can confirm. Avoid guesses or guarantees about allergen safety.",
      ]),
      LearningSection("Report changes before they spread", [
        "Tell the supervisor about a spill, a damaged container, or ingredients left out when they should be stored. Ask what should be discarded or set aside under the workplace’s instructions. If there is a concern about an order already prepared, share the order number or table and tell the person handling customer communication. At closing, distinguish tools still waiting to be cleaned from those ready to use. A clear handoff helps the next worker start with a clean, organized station.",
        "If a rush pulls you away from a cleaning task, tell the lead which surfaces are ready and which still need attention. When you return, check the state of the station again. Another worker may have used equipment you cleaned earlier.",
      ]),
    ],
    takeaways: [
      "Ask someone to show you the cleaning checklist before the first rush.",
      "Confirm ingredients and shared equipment before answering an allergy question.",
      "Put questionable ingredients aside as instructed and tell the supervisor promptly.",
    ],
    phrases: [
      LearningPhrase("이 도구는 어떻게 세척하나요?", "How should I wash this tool?"),
      LearningPhrase("재료를 먼저 확인하겠습니다.", "I’ll check the ingredients first."),
    ],
  ),
  LearningArticle(
    id: "cleaning-equipment",
    category: LearningCategory.essentials,
    title: "Cleaning and handling equipment safely",
    summary: "Ask for training, control access to hazards, and report faults promptly.",
    readingMinutes: 2,
    sections: [
      LearningSection("Prepare for the job", [
        "Before cleaning a new area, confirm the boundaries, which surfaces are included, and when people can enter. Ask where to find labels, instructions, and protective equipment. Use only the tools and products you have been trained to use. Follow product instructions and ask before combining or changing products. If an unlabeled bottle is handed to you, find out what it contains and how it is used before handling it.",
      ]),
      LearningSection("Work around other people", [
        "Place the workplace’s warning sign when a floor is wet and choose a method that leaves a safe route where possible. If you need to move a heavy item, check whether equipment or a second person is available. Tell nearby people if a cable, leak, or spill could affect them. Stop using a machine if it is damaged or behaves unexpectedly, and ask the responsible person how to secure it. Avoid improvising repairs on machinery you do not know.",
      ]),
      LearningSection("Finish and report", [
        "Use the room or station checklist to confirm the work is complete. Put tools away in the assigned area and report missing supplies or anything left unresolved. If you find a customer’s belongings, follow the lost-property procedure and share only the details needed to hand it over. Ask where to record recurring hazards so they can be corrected. During training, practice telling someone where a hazard is and what is happening in one clear sentence.",
        "Ask how the team signals that a space is ready to reopen. Some tasks involve several workers and a handoff between cleaning and inspection. Wait for the appropriate confirmation before removing a warning sign or reopening an area to customers.",
      ]),
    ],
    takeaways: [
      "Ask for a demonstration before starting with unfamiliar equipment.",
      "Keep enough space around a wet area for people to pass safely.",
      "Report a faulty tool and follow the workplace procedure to keep others from using it.",
    ],
    phrases: [
      LearningPhrase(
        "이 장비 사용법을 보여 주실 수 있나요?",
        "Could you show me how to use this equipment?",
      ),
      LearningPhrase(
        "장비에 문제가 있는 것 같습니다.",
        "I think there is a problem with the equipment.",
      ),
    ],
  ),
  LearningArticle(
    id: "korean-introductions",
    category: LearningCategory.phrases,
    title: "Useful Korean for greetings and introductions",
    summary: "Practice a short introduction you can adapt to an interview or first shift.",
    readingMinutes: 2,
    sections: [
      LearningSection("Build a two-sentence introduction", [
        "Start with a greeting and your name. Add one fact the other person needs right now: that you are here for an interview, that you are starting your first shift, or that you are covering a station. Use your own name when you practice and choose the sentence that fits your situation. A short introduction is easier to say clearly in a noisy workplace than a memorized paragraph.",
      ]),
      LearningSection("Use the same building blocks at work", [
        "When you greet a customer, a simple hello and an offer to help can open the conversation. When you meet a coworker, introduce yourself and ask where you should start. If you arrive when a supervisor is busy, say hello, mention your scheduled shift, and ask if you should wait nearby. Learn one phrase for leaving, too, so you can say goodbye without interrupting someone in the middle of an order.",
      ]),
      LearningSection("Practice with realistic interruptions", [
        "Say your introduction aloud at a comfortable speed. Ask a practice partner to ask for your name again or to point you to a different person. Repeat your name, thank them, and start the next conversation with the same structure. If pronunciation is difficult, pause between the greeting and the name. Aim to communicate the information reliably under different conditions. After practice, check that you can substitute your own name and role without changing the rest of the sentence.",
        "You can also practice responding when someone introduces themselves first. Greet them, repeat their preferred name or title if you understood it, and share your own name. Ask them to repeat it if necessary. That makes the introduction useful in both directions.",
      ]),
    ],
    takeaways: [
      "Practice your greeting once for an interview and once for a first shift.",
      "Pause before your name to give the listener time to follow.",
      "Prepare a short goodbye for the coworker who takes over your station.",
    ],
    phrases: [
      LearningPhrase("안녕하세요. [이름]입니다.", "Hello. I’m [name]."),
      LearningPhrase("오늘 처음 근무합니다.", "This is my first shift today."),
      LearningPhrase("먼저 들어가 보겠습니다. 감사합니다.", "I’m heading out now. Thank you."),
    ],
  ),
  LearningArticle(
    id: "korean-instructions",
    category: LearningCategory.phrases,
    title: "Useful Korean for understanding instructions",
    summary:
        "Ask for repetition or a demonstration and confirm a specific detail.",
    readingMinutes: 2,
    sections: [
      LearningSection("Learn the signals in a task", [
        "Listen for clues about order such as 먼저, meaning first, and 다음에, meaning next. Look for a quantity, location, or time that tells you exactly what to do. You can understand a task without catching every word if you can confirm those details. If a word is unfamiliar, point to the relevant item where appropriate and ask its name. Keep a short list of recurring words instead of trying to memorize every sentence from a shift.",
      ]),
      LearningSection("Ask a narrow question", [
        "A narrow question makes it easier for someone to help. If you understood the task but missed the quantity, ask how many. If a station has several shelves, ask which one the person means. Request a demonstration when an instruction involves unfamiliar equipment or a technique you have not seen. After the demonstration, repeat the first step and ask whether you understood it correctly before doing it independently.",
      ]),
      LearningSection("Practice checking back", [
        "Imagine you heard that something goes on the lower shelf, but you are unsure whether the instruction applies to clean trays or unopened stock. State what you think you heard, identify the item, and ask. Practice the same routine for a room number or the time a task is due. During a busy shift, make the confirmation short enough for a quick reply. If an answer still leaves you uncertain about safety, pause and seek another explanation before proceeding.",
        "Make your vocabulary list action-oriented. Pair each word for a location or tool with a sentence you are likely to hear. Test whether you can point to the right place or explain the first step after hearing the sentence aloud.",
      ]),
    ],
    takeaways: [
      "Use first and next to check the order of steps.",
      "Repeat one uncertain detail rather than agreeing vaguely.",
      "Ask to see an example when words alone leave the method unclear.",
    ],
    phrases: [
      LearningPhrase("조금 천천히 말씀해 주세요.", "Please speak a little more slowly."),
      LearningPhrase("몇 개 준비하면 될까요?", "How many should I prepare?"),
      LearningPhrase("이렇게 하면 될까요?", "Is it okay to do it this way?"),
    ],
  ),
  LearningArticle(
    id: "korean-problems",
    category: LearningCategory.phrases,
    title: "Useful Korean for apologizing and solving problems",
    summary: "Acknowledge a problem and give a clear, realistic next step.",
    readingMinutes: 2,
    sections: [
      LearningSection("Keep the apology specific", [
        "If you made a mistake, say what happened in simple words and acknowledge the inconvenience. Then say what you will check or who you will ask for help. In a crowded shop, a short apology and an accurate next step are useful. Do not assume the cause of a problem before checking. If you are unsure whether a customer received the wrong order or placed a different order, repeat the order details and look them up.",
      ]),
      LearningSection("Use a handoff phrase", [
        "Some requests need another person’s authority, such as refunds, replacements, or safety complaints. Tell the customer you will ask the person in charge. When speaking to that person, identify the order or location and describe the problem in neutral language. If you already moved an item aside or paused a task, say so. Return to the customer with confirmed information if that is part of your role.",
      ]),
      LearningSection("Practice a short sequence", [
        "Start with a realistic example, such as handing over the wrong size of drink. Say you are sorry, confirm the order, and offer to check the next step. Then practice a situation with an unknown cause, such as an item missing from a bag. Use the same structure without claiming that you know what happened. If an interaction becomes threatening, prioritize safety and seek help. Courteous Korean can make communication clearer, but you do not need to manage a dangerous situation alone.",
        "When you offer to check a problem, remember to return with an update even if you cannot resolve it yourself. Give the listener one confirmed fact and tell them who will follow up. This is useful when another employee takes over before you finish.",
      ]),
    ],
    takeaways: [
      "Pair an apology with a specific next step you can actually carry out.",
      "Report facts to your supervisor before suggesting a cause.",
      "Avoid promising a refund, replacement, or exact wait time without confirmation.",
    ],
    phrases: [
      LearningPhrase("불편을 드려 죄송합니다.", "I’m sorry for the inconvenience."),
      LearningPhrase("주문을 다시 확인해 보겠습니다.", "I’ll check the order again."),
      LearningPhrase("담당자에게 말씀드리겠습니다.", "I’ll let the person in charge know."),
    ],
  ),
  LearningArticle(
    id: "korean-schedules",
    category: LearningCategory.phrases,
    title: "Useful Korean for scheduling and breaks",
    summary:
        "Confirm times, ask for coverage, and make your availability clear.",
    readingMinutes: 2,
    sections: [
      LearningSection("Name the date and time", [
        "When you ask about a shift, say the date or day and the start or end time you want to confirm. If a message says morning or evening and you need a precise answer, ask for the exact time. Write down the agreed hours after confirming them. When you offer availability, use the days and hours that are actually possible for you. Give yourself time to check your class schedule or transport if you are unsure.",
      ]),
      LearningSection("Ask about breaks early", [
        "At the beginning of a shift, ask when your break is planned and who covers your station. If the team asks you to take a break later, confirm the new time. If you are still expected to watch customers or answer requests, ask who is actually covering and how the time will be recorded. A clear question about coverage often makes the practical issue easier for everyone to understand.",
      ]),
      LearningSection("Practice a change request", [
        "Imagine your usual shift overlaps a class next week. Identify the exact shift, explain that you have a conflict, and ask whether there is another option. If you can take another time, give that specific time. Wait for approval before relying on the change, and ask whether the roster was updated. If you need a few minutes to check, say when you can reply. You can be polite and still decline hours you cannot work.",
        "Your message can be short when availability changes. Give the time you can work and identify the time you cannot. Then ask whether the employer can confirm a different shift. Practice saying the times aloud before sending or calling.",
      ]),
    ],
    takeaways: [
      "Repeat numbers separately if the room is noisy or a time is unclear.",
      "Ask about start time, end time, and break coverage before the shift begins.",
      "Confirm changes in the agreed channel using the exact date and time.",
    ],
    phrases: [
      LearningPhrase("오늘 몇 시에 끝나요?", "What time do I finish today?"),
      LearningPhrase("쉬는 시간은 언제인가요?", "When is my break?"),
      LearningPhrase(
        "일정 확인하고 말씀드리겠습니다.",
        "I’ll check my schedule and let you know.",
      ),
    ],
  ),
  LearningArticle(
    id: "contracts-and-wages",
    category: LearningCategory.rights,
    title: "Employment contracts and wage records",
    summary: "Know what to check before signing and what to keep after payday.",
    readingMinutes: 2,
    sections: [
      LearningSection("Read the agreement", [
        "Ask for a written employment agreement and time to review it. Check who the employer is, where you will work, the duties, pay arrangement, expected hours, and any planned days off. Compare these details with what you were offered. If an explanation and the written terms differ, ask which terms apply and request an updated written copy. The Labor Standards Act addresses providing employment terms and wage statements; consult the official guidance for how those provisions apply to your work.",
      ]),
      LearningSection("Compare what you worked and what you were paid", [
        "Keep your own simple record of dates, start and end times, breaks, and agreed changes. Retain your contract and wage statements in a safe place. At payday, compare the relevant dates and hours with the statement, and ask for an explanation of any differences or deductions you do not understand. If a supervisor asks you to fill out a new time record, check it against your own notes before confirming it.",
      ]),
      LearningSection("Raise a discrepancy with facts", [
        "For an unexplained difference, identify the pay period and the specific shift or item. Ask for an explanation or correction in writing and keep the response. If the issue remains unresolved or you are concerned about raising it yourself, use an official labor support channel. A university adviser or the Seoul foreign-resident support service can help you find an appropriate resource. Keep records of your own work and avoid gathering data about other workers or customers.",
        "Before a support appointment, arrange your records by date and write the question you want answered. If the difference is about several shifts, bring one clear example plus the other records. That helps a counselor see where the discrepancy begins.",
      ]),
    ],
    takeaways: [
      "Ask for a copy of the signed agreement before your first shift.",
      "Keep a separate personal record of worked hours and breaks.",
      "Ask for help if wages are missing or you are pressured to sign an inaccurate record.",
    ],
    phrases: [
      LearningPhrase(
        "근로계약서 사본을 받을 수 있을까요?",
        "Could I get a copy of the employment contract?",
      ),
      LearningPhrase(
        "급여명세서를 확인하고 싶습니다.",
        "I’d like to check my wage statement.",
      ),
    ],
    sources: [_laborAct, _moel, _seoul],
    lastReviewed: _rightsReviewed,
  ),
  LearningArticle(
    id: "hours-and-breaks",
    category: LearningCategory.rights,
    title: "Working hours, rest, and breaks",
    summary: "Confirm schedules and learn how to check which rules apply.",
    readingMinutes: 2,
    sections: [
      LearningSection("Distinguish planned hours from actual time", [
        "Before starting, ask for the expected start and finish, how shifts are recorded, and when breaks are scheduled. Track what you actually did, including requested opening or closing tasks and any shift extension. If your record differs from the roster, ask how the difference should be corrected. A weekly schedule and a record of actual time serve different purposes, so keep both when available.",
      ]),
      LearningSection("Clarify break coverage", [
        "Ask when your break takes place and who covers your tasks. If you are expected to keep serving customers or monitoring a register, record what happened and ask how the time is treated. The Labor Standards Act addresses working hours and recess. The rules that apply to you can depend on the workplace and the circumstances, so check the official information or ask a labor adviser before drawing a conclusion about a specific shift.",
      ]),
      LearningSection("Check conflicts before agreeing", [
        "If the employer requests an additional shift, ask for the exact times and compare them with your class commitments and any applicable immigration permission. A labor-hours question and an immigration-permission question may require different advice. Keep the proposed change and the final confirmation in writing where possible. If shifts are extended repeatedly or breaks are regularly interrupted, take your schedule, time notes, and agreement to a qualified help service. A specific example is more useful in a consultation than an estimate of how often problems occur.",
        "When you speak to an adviser, describe the actual duties you were asked to perform during the disputed time. For example, explain whether you stayed at the counter and answered customers. This is more informative than simply describing the period as a break.",
      ]),
    ],
    takeaways: [
      "Confirm how opening and closing work, breaks, and extensions are recorded.",
      "Record an interrupted break with the date and what you were asked to do.",
      "Ask labor and immigration advisers the questions relevant to each area.",
    ],
    phrases: [
      LearningPhrase(
        "쉬는 시간에는 누가 계산대를 봐 주시나요?",
        "Who will cover the register during my break?",
      ),
      LearningPhrase("근무 기록을 확인해 주실 수 있나요?", "Could you check my time record?"),
    ],
    sources: [_laborAct, _moel],
    lastReviewed: _rightsReviewed,
  ),
  LearningArticle(
    id: "student-work-permission",
    category: LearningCategory.rights,
    title: "D-2 and D-4 work authorization basics",
    summary: "Check your exact status, proposed job, and permission before starting.",
    readingMinutes: 2,
    sections: [
      LearningSection("Start with your specific status", [
        "Study in Korea describes a part-time employment permission process for eligible international students. A D-2 or D-4 label alone does not settle eligibility. Confirm your precise status, enrollment circumstances, and any requirements that apply to the work you are offered. Your university’s international student office can help you identify the relevant process. Use Immigration or HiKorea for official guidance about your own situation.",
      ]),
      LearningSection("Verify the actual work", [
        "Take the job details to that conversation, including the employer, workplace location, duties, proposed schedule, and planned start date. An employer’s willingness to hire you and a job listing’s visa labels do not give you authorization. Ask about trial shifts, training, or other duties before doing them if their status is unclear. Keep the offer and any requested documents in a safe place, and wait for the required permission before starting work.",
      ]),
      LearningSection("Recheck when conditions change", [
        "If the employer proposes a different branch, different duties, another job, or a change to your schedule, ask whether any further permission or reporting is needed. Recheck when your enrollment or immigration status changes too. Keep the official response or permission document so you can refer to it if details are disputed. This guide helps you prepare questions; it cannot decide whether you are eligible. If an employer pressures you to start before you can verify authorization, ask to postpone the start and get independent guidance.",
        "Keep the employer informed about your expected start date without promising it before your status is clear. If a job offer has a deadline, ask how long they can hold the position while you obtain guidance. Write down any revised agreement.",
      ]),
    ],
    takeaways: [
      "Ask your university which documents to bring for your exact student status.",
      "Check whether the proposed workplace, duties, and schedule fit the permission you need.",
      "Confirm changes with an official source before relying on a previous approval.",
    ],
    phrases: [
      LearningPhrase(
        "근무를 시작하기 전에 허가가 필요한지 확인하고 싶습니다.",
        "I’d like to check whether I need permission before starting work.",
      ),
      LearningPhrase(
        "근무 장소가 바뀌면 어떻게 해야 하나요?",
        "What should I do if the workplace location changes?",
      ),
    ],
    sources: [_study, _hiKorea],
    lastReviewed: _rightsReviewed,
  ),
  LearningArticle(
    id: "unsafe-work-and-help",
    category: LearningCategory.rights,
    title: "Unsafe work, mistreatment, and seeking help",
    summary: "Protect yourself, record useful facts safely, and find appropriate support.",
    readingMinutes: 2,
    sections: [
      LearningSection("Prioritize immediate safety", [
        "If a machine, spill, threat, or other situation makes you feel unsafe, move to a safer place if you can and alert someone who can assist. Follow the workplace emergency procedure when it is safe to do so. For immediate danger or a serious injury, seek emergency assistance. You do not need to finish a task before getting help. Ask where safety instructions and emergency procedures are kept before an incident happens.",
      ]),
      LearningSection("Record what you can safely verify", [
        "After you are safe, note what happened, when and where, what you were asked to do, and whom you told. Keep relevant messages, your own schedule, or your contract if you already have them. Avoid taking private customer information or putting yourself at risk to collect proof. If you reported a problem previously, record how the workplace responded. These details can help a counselor understand what support or reporting options are appropriate.",
      ]),
      LearningSection("Find support outside the workplace", [
        "You can ask for help if you experience threats, mistreatment, unpaid work, or pressure to do something unsafe. The Ministry of Employment and Labor provides official labor information and routes for seeking assistance. Seoul’s foreign-resident guidance lists counseling and referrals, and your university can help you locate support in your area. If you are worried about language or immigration questions, ask what interpretation and confidential guidance are available before sharing sensitive details. Choose a channel that fits the issue and your immediate safety needs.",
        "If you are supporting a coworker, ask what practical help they want, such as finding an interpreter or locating an official service. Let them control what they share. In an urgent situation, getting to safety takes priority over documenting events.",
      ]),
    ],
    takeaways: [
      "Plan whom to tell when the person who normally supervises you is unavailable.",
      "Write a short factual timeline after you reach safety.",
      "Ask an official support service about options before agreeing to an unsafe return to work.",
    ],
    phrases: [
      LearningPhrase(
        "위험해서 지금 작업을 멈췄습니다.",
        "I stopped the task because it was unsafe.",
      ),
      LearningPhrase("통역을 받을 수 있을까요?", "Could I get interpretation support?"),
    ],
    sources: [_safety, _seoul, _laborAct],
    lastReviewed: _rightsReviewed,
  ),
];
