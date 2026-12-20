import 'package:flutter/foundation.dart';

class SkillItem {
  final String title;
  final String category;
  final String description;
  final List<String> keyCompetencies;
  final String careerOutlook;
  final String averageSalary;
  final List<AssessmentQuestion> assessmentQuestions;
  final String emoji;
  final String basicsTopics;
  final String coreTopics;
  final String advancedTopics;

  SkillItem({
    required this.title,
    required this.category,
    required this.description,
    required this.keyCompetencies,
    required this.careerOutlook,
    required this.averageSalary,
    required this.assessmentQuestions,
    this.emoji = '📘',
    this.basicsTopics = 'Fundamentals · Key Terms · Core Rules',
    this.coreTopics = 'Problem Solving · Practice · Real Examples',
    this.advancedTopics = 'Deep Concepts · Optimization · Mastery',
  });
}

class SkillCategoryData {
  final String title;
  final List<SkillItem> skills;

  SkillCategoryData({
    required this.title,
    required this.skills,
  });
}

class AssessmentQuestion {
  final String question;
  final List<String> options;
  final int correctIndex;

  AssessmentQuestion({
    required this.question,
    required this.options,
    required this.correctIndex,
  });
}

class SkillRepository {
  static const Map<String, String> _domainOutlooks = {
    'Technology & Programming': 'High tech & software demand',
    'Computer Science': 'Core engineering & tech interviews',
    'Mathematics': 'Essential for STEM, AI & analytics',
    'General Knowledge': 'Competitive exams & awareness',
    'Science': 'Research, STEM & innovation',
    'English & Communication': 'Career & global communication',
    'Aptitude & Reasoning': 'Placements & competitive exams',
    'Business & Finance': 'Leadership, startups & finance',
  };

  static const Map<String, String> _subjectDescriptions = {
    // 1. Technology & Programming (23)
    'C Programming':
        'The foundation of modern computing. Master pointers, memory management, and low-level control to understand how software truly runs on hardware.',
    'C++':
        'Powerhouse language behind game engines, high-frequency trading, and browsers. Combine object-oriented design with blazing-fast STL performance.',
    'Java':
        'Trusted by global enterprises and Android backends alike. Build rock-solid, scalable applications with strong typing and the JVM ecosystem.',
    'Python':
        'Readable, versatile, and beginner-friendly yet powerful enough for AI, automation, and web backends. Go from first script to real-world projects fast.',
    'JavaScript':
        'The language of the interactive web. Bring websites to life with async programming, DOM control, and modern ES6+ patterns.',
    'PHP':
        'Powers a massive share of the web from blogs to e-commerce. Learn server-side scripting, form handling, and database-driven websites.',
    'PHP / Laravel':
        'Build full-featured web apps cleanly and fast using Laravel’s expressive routing, Eloquent ORM, authentication, and MVC architecture.',
    'Dart':
        'Client-optimized, strongly typed language built for smooth UIs. Master null safety, async streams, and clean OOP for cross-platform apps.',
    'Flutter Developer':
        'Create natively compiled mobile, web, and desktop apps from a single codebase with expressive widgets, smooth animations, and reactive state.',
    'HTML':
        'Every webpage starts here. Structure clean, accessible, SEO-friendly content using semantic tags, forms, and modern media elements.',
    'CSS':
        'Turn plain markup into polished, responsive interfaces. Master Flexbox, Grid, animations, and adaptive layouts for every screen size.',
    'React.js':
        'Industry-standard library for fast, component-driven web UIs. Manage state, hooks, and API data to build snappy single-page applications.',
    'Node.js':
        'Run JavaScript on the server to build fast, event-driven APIs, real-time apps, and scalable backend services.',
    'Angular':
        'Full-featured TypeScript framework for large-scale enterprise web apps with built-in routing, dependency injection, and RxJS streams.',
    'Vue.js':
        'Approachable, lightweight frontend framework that scales effortlessly from small interactive widgets to complete single-page apps.',
    '.NET / C#':
        'Build high-performance web APIs, cloud services, and desktop apps with Microsoft’s modern, type-safe C# and ASP.NET Core ecosystem.',
    'SQL':
        'Speak directly to databases. Write crisp queries, joins, aggregations, and window functions to turn raw tables into clear answers.',
    'Database Management Systems (DBMS)':
        'Understand how databases store, index, and protect data reliably using normalization, ACID transactions, and concurrency control.',
    'Data Structures & Algorithms':
        'Sharpen your problem-solving edge for top tech interviews and efficient code—master trees, graphs, dynamic programming, and Big-O.',
    'Object-Oriented Programming (OOP)':
        'Write modular, reusable, maintainable software by modeling real-world systems with encapsulation, inheritance, and SOLID principles.',
    'Software Development':
        'Bridge coding and real-world delivery with Git workflows, automated testing, CI/CD pipelines, and clean architecture.',
    'API Development':
        'Design secure, well-documented REST and GraphQL APIs with proper authentication, rate limiting, and clean error handling.',
    'Full Stack Development':
        'Own the complete product lifecycle—connect polished frontend interfaces to reliable backend APIs, databases, and cloud deployments.',

    // 2. Computer Science (12)
    'Computer Networks':
        'Discover how data travels across the globe—from IP packets and DNS lookups to TCP/HTTP, routing, and network security.',
    'Operating Systems':
        'Look under the hood of every device: understand processes, threads, CPU scheduling, virtual memory, and deadlock prevention.',
    'Software Engineering':
        'Learn how teams plan, design, test, and maintain reliable software systems at scale without breaking things as they grow.',
    'Database Management':
        'Go beyond basic queries to design clean schemas, tune slow queries, and scale databases with replication and sharding.',
    'Computer Architecture':
        'See how CPUs execute instructions at lightning speed through registers, pipelining, cache hierarchies, and multicore design.',
    'Cloud Computing':
        'Deploy and scale applications globally on demand using virtual machines, serverless functions, containers, and Kubernetes.',
    'Distributed Systems':
        'Learn how giant services stay fast and reliable across many machines using consensus, replication, and fault-tolerant design.',
    'Computer Organization':
        'Connect digital logic to real hardware—explore logic gates, binary arithmetic, addressing modes, interrupts, and memory buses.',
    'Theory of Computation':
        'Explore the mathematical limits of what computers can solve, from finite automata and grammars to Turing machines and P vs NP.',
    'Compiler Design':
        'Understand how human-readable code becomes machine instructions through lexing, parsing, semantic checks, and optimization.',
    'Microprocessors':
        'Master the hardware-software bridge—learn registers, assembly instructions, interrupts, and peripheral interfacing.',
    'System Design':
        'Architect systems that handle millions of users using load balancers, caching, CDNs, message queues, and smart partitioning.',

    // 3. Mathematics (10)
    'Basic Mathematics':
        'Build rock-solid speed and accuracy in fractions, percentages, ratios, and mental estimation for everyday life and exams.',
    'Algebra':
        'Turn real-world problems into equations. Master linear systems, quadratics, functions, and logarithms with confidence.',
    'Geometry':
        'Develop sharp spatial intuition—solve problems with angles, triangles, circles, areas, and coordinate proofs.',
    'Statistics':
        'Make sense of data and uncertainty using averages, variance, distributions, hypothesis testing, and regression.',
    'Logical Reasoning':
        'Train structured, crystal-clear thinking using truth tables, syllogisms, deductions, and formal argument analysis.',
    'Calculus':
        'Model change and optimization in physics, economics, and AI through limits, derivatives, integrals, and differential equations.',
    'Probability':
        'Quantify risk and likelihood—master conditional probability, Bayes’ theorem, combinatorics, and expected value.',
    'Linear Algebra':
        'The mathematical engine behind 3D graphics, machine learning, and data science—master vectors, matrices, and eigenvalues.',
    'Discrete Mathematics':
        'The math behind computer science: master sets, graph theory, combinatorics, induction, and modular arithmetic.',
    'Trigonometry':
        'Connect angles and waves to real-world engineering, navigation, and physics using identities and the unit circle.',

    // 4. General Knowledge (10)
    'Indian History':
        'Journey from ancient civilizations and great empires to the freedom struggle and modern India’s defining milestones.',
    'Geography':
        'Understand our planet’s landscapes, rivers, monsoons, resources, and how physical geography shapes human life.',
    'General Science':
        'Grasp the everyday science behind electricity, light, human health, space missions, and key scientific laws.',
    'Current Affairs':
        'Stay sharp on national policies, global summits, economic shifts, and major science & technology breakthroughs.',
    'Indian Constitution':
        'Know your rights, duties, and how India’s Parliament, Judiciary, and federal democracy work in practice.',
    'World Knowledge':
        'Build global awareness across world capitals, currencies, international organizations, landmarks, and trade.',
    'Indian Economy':
        'Understand how GDP, inflation, RBI monetary policy, and the Union Budget shape markets and everyday life.',
    'Important Personalities':
        'Learn from the scientists, leaders, Nobel laureates, and reformers whose ideas changed history.',
    'Sports Knowledge':
        'Master the rules, trophies, records, and governing bodies of the Olympics, cricket, football, and global sports.',
    'Awards & Recognition':
        'Know the prestige, history, and landmark winners of the Bharat Ratna, Padma awards, Nobel Prizes, Oscars, and more.',

    // 5. Science (10)
    'Physics':
        'Uncover the laws governing motion, energy, optics, electricity, and the quantum universe.',
    'Chemistry':
        'Explore how atoms bond, react, and transform—from acids and bases to organic molecules and reaction kinetics.',
    'Biology':
        'Understand living systems from cellular machinery and photosynthesis to ecosystems, evolution, and immunity.',
    'Environmental Science':
        'Learn how ecosystems stay in balance and how sustainability, conservation, and climate action protect our planet.',
    'Astronomy':
        'Look up at the cosmos—explore planets, star lifecycles, galaxies, black holes, and distant exoplanets.',
    'Biotechnology':
        'See how biology meets engineering in PCR, genetic cloning, CRISPR gene editing, and modern biopharma.',
    'Genetics':
        'Decode how traits pass across generations through DNA replication, Mendelian laws, mutations, and genomics.',
    'Human Anatomy':
        'Map the human body’s remarkable systems—skeletal, muscular, circulatory, nervous, and hormonal balance.',
    'Microbiology':
        'Discover the unseen world of bacteria, viruses, and fungi—and how they drive both health and disease.',
    'Space Science':
        'Explore how rockets, satellites, orbital mechanics, and deep-space probes push humanity beyond Earth.',

    // 6. English & Communication (10)
    'English Grammar':
        'Write and speak with precision by mastering tenses, clauses, modifiers, and error-free sentence structure.',
    'Vocabulary':
        'Express ideas vividly and score higher in exams using root words, idioms, phrasal verbs, and precise word choice.',
    'Sentence Formation':
        'Turn scattered thoughts into crisp, natural, well-punctuated sentences that flow effortlessly.',
    'Reading Comprehension':
        'Read faster and deeper—spot main ideas, infer hidden tone, and dissect dense passages with confidence.',
    'Communication Skills':
        'Connect better in every room through active listening, empathy, clear speaking, and persuasive storytelling.',
    'Spoken English':
        'Speak fluently and naturally in daily conversations, group discussions, and impromptu situations.',
    'Writing Skills':
        'Craft clear emails, compelling essays, structured reports, and persuasive copy that people actually want to read.',
    'Professional Communication':
        'Stand out at work with sharp meeting etiquette, crisp stakeholder updates, proposals, and executive summaries.',
    'Business English':
        'Navigate global workplaces smoothly—from client calls and meeting minutes to pitches and contracts.',
    'Interview Communication':
        'Ace HR and technical interviews with confident introductions, STAR-method stories, and smart negotiation.',

    // 7. Aptitude & Reasoning (12)
    'Quantitative Aptitude':
        'Solve placement and competitive-exam math fast using smart shortcuts for percentages, ratios, time-work, and profit-loss.',
    'Verbal Ability':
        'Master para-jumbles, cloze tests, and sentence correction to boost your verbal score in any aptitude test.',
    'Number Series':
        'Spot hidden arithmetic, geometric, prime, and multi-level patterns in seconds under exam time pressure.',
    'Puzzles':
        'Tackle multi-variable floor, box, and scheduling puzzles systematically without getting lost in clues.',
    'Data Interpretation':
        'Extract fast, accurate answers from tables, bar charts, pie charts, and mixed business caselets.',
    'Blood Relations':
        'Untangle complex multi-generation family trees and coded relationships cleanly on the first try.',
    'Coding-Decoding':
        'Break letter shifts, number substitutions, and new-pattern matrix codes with repeatable speed.',
    'Direction Sense':
        'Track turns, shadows, and shortest Pythagorean distances effortlessly in any direction puzzle.',
    'Non-Verbal Reasoning':
        'Sharpen visual pattern recognition for mirror images, paper folding, cube-dice, and spatial rotations.',
    'Seating Arrangement':
        'Solve linear, circular, and dual-row seating puzzles accurately with clean visual anchoring.',
    'Analytical Reasoning':
        'Make sound decisions under complex constraints, cause-effect chains, and selection rules.',

    // 8. Business & Finance (12)
    'Entrepreneurship':
        'Turn an idea into a real venture—validate problems, build an MVP, pitch investors, and master unit economics.',
    'Marketing':
        'Understand what makes customers choose you through sharp positioning, branding, funnels, and pricing.',
    'Economics':
        'See how supply, demand, inflation, GDP, and central bank policies drive businesses and everyday decisions.',
    'Financial Literacy':
        'Take control of your personal money—budget smarter, manage credit and taxes, and build lasting financial security.',
    'Business Management':
        'Lead teams and operations effectively using clear KPIs, organizational planning, and change management.',
    'Digital Marketing':
        'Grow brands online with SEO, social media, Google Ads, email funnels, and data-backed conversion optimization.',
    'Human Resource Management':
        'Build great workplaces—master hiring, onboarding, performance reviews, culture, and talent retention.',
    'Accounting':
        'Read the language of business: master debits, credits, balance sheets, P&L statements, and cash flow.',
    'Financial Management':
        'Make smart capital decisions using time value of money, NPV, IRR, risk analysis, and business valuation.',
    'Project Management':
        'Deliver projects on time and on budget using Agile/Scrum, Kanban, critical paths, and stakeholder alignment.',
    'Business Analytics':
        'Turn company data into winning decisions with KPIs, SQL, dashboards, A/B testing, and forecasting.',
    'Investment Basics':
        'Grow wealth steadily—understand stocks, bonds, index funds, compounding, and smart portfolio diversification.',
  };

  static SkillItem _buildSkill({
    required String title,
    required String category,
    String emoji = '📘',
    String? basics,
    String? core,
    String? advanced,
    String? description,
    String? outlook,
    String? salary,
  }) {
    final b = basics ?? 'Core Concepts · Syntax & Terms · First Steps';
    final c = core ?? 'Applied Practice · Patterns · Problem Solving';
    final a = advanced ?? 'Architecture · Edge Cases · Real-World Mastery';
    return SkillItem(
      title: title,
      category: category,
      emoji: emoji,
      basicsTopics: b,
      coreTopics: c,
      advancedTopics: a,
      description:
          description ??
          _subjectDescriptions[title] ??
          'Find your $title starting point and build a structured roadmap from beginner to advanced.',
      keyCompetencies: [b, c, a, '35-MCQ Assessment Bank'],
      careerOutlook: outlook ?? _domainOutlooks[category] ?? 'High demand across industry & academics',
      averageSalary: salary ?? '\$85,000 - \$135,000',
      assessmentQuestions: const [],
    );
  }

  static final List<SkillCategoryData> categories = [
    // 1. Technology & Programming (23 subjects)
    SkillCategoryData(
      title: 'Technology & Programming',
      skills: [
        _buildSkill(
          title: 'C Programming',
          category: 'Technology & Programming',
          emoji: '⚙️',
          basics: 'Variables · Operators · Control Flow',
          core: 'Arrays · Pointers · Functions & Structs',
          advanced: 'Memory Allocation · File I/O · Bitwise Ops',
        ),
        _buildSkill(
          title: 'C++',
          category: 'Technology & Programming',
          emoji: '🧩',
          basics: 'Syntax · References · Functions',
          core: 'Classes · Inheritance · STL Containers',
          advanced: 'Templates · Smart Pointers · Move Semantics',
        ),
        _buildSkill(
          title: 'Java',
          category: 'Technology & Programming',
          emoji: '☕',
          basics: 'JVM · Data Types · Conditionals',
          core: 'OOP · Collections · Exception Handling',
          advanced: 'Streams · Multithreading · Spring Basics',
        ),
        _buildSkill(
          title: 'Python',
          category: 'Technology & Programming',
          emoji: '🐍',
          basics: 'Variables · Operators · Conditions',
          core: 'Loops · Functions · Lists & Dicts',
          advanced: 'OOP · Exceptions · File handling',
        ),
        _buildSkill(
          title: 'JavaScript',
          category: 'Technology & Programming',
          emoji: '⚡',
          basics: 'Variables · Scope · Functions',
          core: 'DOM · Arrays · Promises & Async/Await',
          advanced: 'Closures · Event Loop · Type-Safe Patterns',
        ),
        _buildSkill(
          title: 'PHP',
          category: 'Technology & Programming',
          emoji: '🐘',
          basics: 'Syntax · Superglobals · Forms',
          core: 'Sessions · MySQL PDO · OOP PHP',
          advanced: 'Composer · Security · REST APIs',
        ),
        _buildSkill(
          title: 'PHP / Laravel',
          category: 'Technology & Programming',
          emoji: '🔥',
          basics: 'Routing · Blade Templates · Artisan',
          core: 'Eloquent ORM · Migrations · Controllers',
          advanced: 'Queues · Auth Guards · API Resources',
        ),
        _buildSkill(
          title: 'Dart',
          category: 'Technology & Programming',
          emoji: '🎯',
          basics: 'Null Safety · Types · Functions',
          core: 'Classes · Mixins · Collections',
          advanced: 'Futures · Streams · Isolates',
        ),
        _buildSkill(
          title: 'Flutter Developer',
          category: 'Technology & Programming',
          emoji: '📱',
          basics: 'Widgets · Layouts · Navigation',
          core: 'State Management · Forms · REST APIs',
          advanced: 'Animations · Native Channels · App Release',
        ),
        _buildSkill(
          title: 'HTML',
          category: 'Technology & Programming',
          emoji: '🧱',
          basics: 'Tags · Headings · Links & Media',
          core: 'Semantic HTML · Forms · Tables',
          advanced: 'Accessibility (ARIA) · SEO · Canvas',
        ),
        _buildSkill(
          title: 'CSS',
          category: 'Technology & Programming',
          emoji: '🎨',
          basics: 'Selectors · Box Model · Colors',
          core: 'Flexbox · CSS Grid · Responsive Design',
          advanced: 'Animations · Custom Properties · Architecture',
        ),
        _buildSkill(
          title: 'React.js',
          category: 'Technology & Programming',
          emoji: '⚛️',
          basics: 'JSX · Components · Props',
          core: 'Hooks · State · API Fetching',
          advanced: 'Context · Performance · Next.js Patterns',
        ),
        _buildSkill(
          title: 'Node.js',
          category: 'Technology & Programming',
          emoji: '🟢',
          basics: 'Modules · NPM · File System',
          core: 'Express · Middleware · REST APIs',
          advanced: 'Auth & JWT · Streams · Clustering',
        ),
        _buildSkill(
          title: 'Angular',
          category: 'Technology & Programming',
          emoji: '🅰️',
          basics: 'TypeScript · Components · Templates',
          core: 'Services · DI · Reactive Forms',
          advanced: 'RxJS · Lazy Loading · NgRx',
        ),
        _buildSkill(
          title: 'Vue.js',
          category: 'Technology & Programming',
          emoji: '💚',
          basics: 'Directives · Templates · Reactivity',
          core: 'Composition API · Vue Router · Pinia',
          advanced: 'SSR · Custom Composables · Optimization',
        ),
        _buildSkill(
          title: '.NET / C#',
          category: 'Technology & Programming',
          emoji: '🔷',
          basics: 'C# Types · LINQ Basics · Classes',
          core: 'ASP.NET Core · Entity Framework · DI',
          advanced: 'Async Tasks · Microservices · Clean Arch',
        ),
        _buildSkill(
          title: 'SQL',
          category: 'Technology & Programming',
          emoji: '🗄️',
          basics: 'SELECT · WHERE · ORDER BY',
          core: 'JOINs · GROUP BY · Subqueries',
          advanced: 'Indexes · Window Functions · Query Tuning',
        ),
        _buildSkill(
          title: 'Database Management Systems (DBMS)',
          category: 'Technology & Programming',
          emoji: '🗃️',
          basics: 'ER Diagrams · Keys · Relational Model',
          core: 'Normalization · SQL · Transactions',
          advanced: 'ACID · Concurrency · Indexing & B-Trees',
        ),
        _buildSkill(
          title: 'Data Structures & Algorithms',
          category: 'Technology & Programming',
          emoji: '🧠',
          basics: 'Big-O · Arrays · Strings & Hashing',
          core: 'Linked Lists · Stacks · Trees & Graphs',
          advanced: 'Dynamic Programming · Greedy · Shortest Path',
        ),
        _buildSkill(
          title: 'Object-Oriented Programming (OOP)',
          category: 'Technology & Programming',
          emoji: '🧱',
          basics: 'Classes · Objects · Constructors',
          core: 'Encapsulation · Inheritance · Polymorphism',
          advanced: 'SOLID Principles · Design Patterns · Interfaces',
        ),
        _buildSkill(
          title: 'Software Development',
          category: 'Technology & Programming',
          emoji: '💻',
          basics: 'Git · Clean Code · Debugging',
          core: 'Testing · Agile · Code Reviews',
          advanced: 'CI/CD · Refactoring · Release Management',
        ),
        _buildSkill(
          title: 'API Development',
          category: 'Technology & Programming',
          emoji: '🔌',
          basics: 'HTTP Methods · Status Codes · JSON',
          core: 'REST Design · Validation · Auth & JWT',
          advanced: 'Rate Limiting · OpenAPI · GraphQL & Caching',
        ),
        _buildSkill(
          title: 'Full Stack Development',
          category: 'Technology & Programming',
          emoji: '🚀',
          basics: 'HTML/CSS · JavaScript · Git',
          core: 'Frontend Framework · Backend API · Database',
          advanced: 'Auth · Cloud Deployment · Scaling & Monitoring',
        ),
      ],
    ),

    // 2. Computer Science (12 subjects)
    SkillCategoryData(
      title: 'Computer Science',
      skills: [
        _buildSkill(title: 'Computer Networks', category: 'Computer Science', emoji: '🌐', basics: 'OSI Model · IP Addressing · DNS', core: 'TCP/UDP · HTTP/HTTPS · Routing', advanced: 'Congestion Control · TLS · Firewalls'),
        _buildSkill(title: 'Operating Systems', category: 'Computer Science', emoji: '🖥️', basics: 'Processes · Threads · System Calls', core: 'CPU Scheduling · Deadlocks · Memory Paging', advanced: 'Virtual Memory · File Systems · Concurrency'),
        _buildSkill(title: 'Software Engineering', category: 'Computer Science', emoji: '📐', basics: 'SDLC · Requirements · UML', core: 'Architecture · Testing · Version Control', advanced: 'DevOps · Maintainability · Risk Management'),
        _buildSkill(title: 'Database Management', category: 'Computer Science', emoji: '💾', basics: 'Tables · Schemas · Constraints', core: 'Joins · Views · Stored Procedures', advanced: 'Sharding · Replication · Query Plans'),
        _buildSkill(title: 'Computer Architecture', category: 'Computer Science', emoji: '🔧', basics: 'ALU · Registers · Instruction Cycle', core: 'Pipelining · Cache Memory · Bus Design', advanced: 'RISC-V · Branch Prediction · Multicore'),
        _buildSkill(title: 'Cloud Computing', category: 'Computer Science', emoji: '☁️', basics: 'IaaS/PaaS/SaaS · Regions · VMs', core: 'Containers · Serverless · Object Storage', advanced: 'Kubernetes · IAM Security · Auto-Scaling'),
        _buildSkill(title: 'Distributed Systems', category: 'Computer Science', emoji: '🔗', basics: 'Latency · Clocks · RPC', core: 'CAP Theorem · Replication · Consensus', advanced: 'Raft/Paxos · Eventual Consistency · Fault Tolerance'),
        _buildSkill(title: 'Computer Organization', category: 'Computer Science', emoji: '🔌', basics: 'Logic Gates · Binary · Flip-Flops', core: 'Addressing Modes · I/O · Control Unit', advanced: 'DMA · Interrupts · Memory Hierarchy'),
        _buildSkill(title: 'Theory of Computation', category: 'Computer Science', emoji: '♾️', basics: 'DFA · NFA · Regular Expressions', core: 'Context-Free Grammars · Pushdown Automata', advanced: 'Turing Machines · Decidability · P vs NP'),
        _buildSkill(title: 'Compiler Design', category: 'Computer Science', emoji: '🛠️', basics: 'Lexical Analysis · Tokens · Grammars', core: 'Parsing · AST · Semantic Analysis', advanced: 'Intermediate Code · Register Allocation · Optimization'),
        _buildSkill(title: 'Microprocessors', category: 'Computer Science', emoji: '🎛️', basics: '8085/8086 · Pinouts · Registers', core: 'Assembly · Addressing · Interrupts', advanced: 'Interfacing · Timers · Embedded Bus'),
        _buildSkill(title: 'System Design', category: 'Computer Science', emoji: '🏗️', basics: 'Load Balancers · DNS · Caching', core: 'Databases · Message Queues · CDN', advanced: 'Consistent Hashing · Sharding · High Availability'),
      ],
    ),

    // 3. Mathematics (10 subjects)
    SkillCategoryData(
      title: 'Mathematics',
      skills: [
        _buildSkill(title: 'Basic Mathematics', category: 'Mathematics', emoji: '➕', basics: 'Arithmetic · Fractions · Percentages', core: 'Ratios · Decimals · Exponents', advanced: 'Word Problems · Number Properties · Estimation'),
        _buildSkill(title: 'Algebra', category: 'Mathematics', emoji: '✖️', basics: 'Expressions · Linear Equations · Inequalities', core: 'Quadratics · Polynomials · Functions', advanced: 'Systems · Logarithms · Complex Numbers'),
        _buildSkill(title: 'Geometry', category: 'Mathematics', emoji: '📐', basics: 'Angles · Triangles · Circles', core: 'Congruence · Area & Volume · Pythagoras', advanced: 'Coordinate Geometry · Proofs · Transformations'),
        _buildSkill(title: 'Statistics', category: 'Mathematics', emoji: '📊', basics: 'Mean · Median · Mode & Range', core: 'Variance · Standard Deviation · Distributions', advanced: 'Hypothesis Testing · Regression · Confidence Intervals'),
        _buildSkill(title: 'Logical Reasoning', category: 'Mathematics', emoji: '🧠', basics: 'Statements · Truth Tables · Patterns', core: 'Syllogisms · Deductions · Venn Diagrams', advanced: 'Formal Proofs · Paradoxes · Game Logic'),
        _buildSkill(title: 'Calculus', category: 'Mathematics', emoji: '∫', basics: 'Limits · Continuity · Basic Derivatives', core: 'Chain Rule · Integration · Optimization', advanced: 'Differential Equations · Series · Multivariable'),
        _buildSkill(title: 'Probability', category: 'Mathematics', emoji: '🎲', basics: 'Sample Space · Events · Basic Rules', core: 'Conditional Probability · Bayes Theorem · Permutations', advanced: 'Random Variables · Expected Value · Markov Chains'),
        _buildSkill(title: 'Linear Algebra', category: 'Mathematics', emoji: '🧮', basics: 'Vectors · Matrices · Dot Product', core: 'Determinants · Linear Systems · Rank', advanced: 'Eigenvalues · SVD · Vector Spaces'),
        _buildSkill(title: 'Discrete Mathematics', category: 'Mathematics', emoji: '🔢', basics: 'Sets · Relations · Functions', core: 'Combinatorics · Graph Theory · Induction', advanced: 'Recurrence Relations · Lattices · Modular Arithmetic'),
        _buildSkill(title: 'Trigonometry', category: 'Mathematics', emoji: '📏', basics: 'Sine · Cosine · Tangent Ratios', core: 'Identities · Unit Circle · Graphs', advanced: 'Inverse Trig · Polar Form · Wave Modeling'),
      ],
    ),

    // 4. General Knowledge (10 subjects)
    SkillCategoryData(
      title: 'General Knowledge',
      skills: [
        _buildSkill(title: 'Indian History', category: 'General Knowledge', emoji: '🏛️', basics: 'Indus Valley · Vedic Era · Empires', core: 'Medieval Dynasties · Freedom Struggle · Reformers', advanced: 'Constitutional Milestones · Post-1947 · Heritage'),
        _buildSkill(title: 'Geography', category: 'General Knowledge', emoji: '🌍', basics: 'Continents · Oceans · Climate Zones', core: 'Rivers · Mountains · Indian Geography', advanced: 'Plate Tectonics · Monsoon · Economic Geography'),
        _buildSkill(title: 'General Science', category: 'General Knowledge', emoji: '🔬', basics: 'Units · Matter · Human Body', core: 'Light · Electricity · Nutrition & Diseases', advanced: 'Space Missions · Modern Tech · Scientific Laws'),
        _buildSkill(title: 'Current Affairs', category: 'General Knowledge', emoji: '📰', basics: 'National News · Summits · Appointments', core: 'Global Events · Policies · Tech Updates', advanced: 'Geopolitics · Economic Indices · Treaties'),
        _buildSkill(title: 'Indian Constitution', category: 'General Knowledge', emoji: '⚖️', basics: 'Preamble · Fundamental Rights · Duties', core: 'Parliament · President · Judiciary', advanced: 'Amendments · Schedules · Federal Structure'),
        _buildSkill(title: 'World Knowledge', category: 'General Knowledge', emoji: '🗺️', basics: 'Capitals · Currencies · Flags', core: 'UN & Bodies · Wonders · Languages', advanced: 'World History · Global Organizations · Trade'),
        _buildSkill(title: 'Indian Economy', category: 'General Knowledge', emoji: '💹', basics: 'GDP · Inflation · Banking Basics', core: 'RBI Policy · Union Budget · Sectors', advanced: 'Fiscal Deficit · Five-Year Plans · Trade'),
        _buildSkill(title: 'Important Personalities', category: 'General Knowledge', emoji: '🌟', basics: 'Scientists · Leaders · Authors', core: 'Nobel Laureates · Innovators · Reformers', advanced: 'Contributions · Historical Impact · Biographies'),
        _buildSkill(title: 'Sports Knowledge', category: 'General Knowledge', emoji: '🏆', basics: 'Olympics · Cricket · Football Rules', core: 'Tournaments · Trophies · Terms', advanced: 'Records · Governing Bodies · Venues'),
        _buildSkill(title: 'Awards & Recognition', category: 'General Knowledge', emoji: '🎖️', basics: 'Bharat Ratna · Padma Awards · Nobel', core: 'Oscars · Booker · Sports Honors', advanced: 'Science Prizes · Citations · Milestones'),
      ],
    ),

    // 5. Science (10 subjects)
    SkillCategoryData(
      title: 'Science',
      skills: [
        _buildSkill(title: 'Physics', category: 'Science', emoji: '⚛️', basics: 'Motion · Force · Work & Energy', core: 'Optics · Electricity · Thermodynamics', advanced: 'Electromagnetism · Quantum · Relativity'),
        _buildSkill(title: 'Chemistry', category: 'Science', emoji: '🧪', basics: 'Atoms · Periodic Table · Bonds', core: 'Acids & Bases · Reactions · Stoichiometry', advanced: 'Organic Chemistry · Electrochemistry · Kinetics'),
        _buildSkill(title: 'Biology', category: 'Science', emoji: '🧬', basics: 'Cell Structure · Tissues · Classification', core: 'Photosynthesis · Respiration · Ecology', advanced: 'Molecular Biology · Evolution · Immunology'),
        _buildSkill(title: 'Environmental Science', category: 'Science', emoji: '🌱', basics: 'Ecosystems · Biodiversity · Natural Resources', core: 'Pollution · Climate Change · Conservation', advanced: 'Sustainability · Carbon Cycle · Environmental Law'),
        _buildSkill(title: 'Astronomy', category: 'Science', emoji: '🔭', basics: 'Solar System · Moon Phases · Stars', core: 'Galaxies · Telescopes · Constellations', advanced: 'Black Holes · Exoplanets · Cosmology'),
        _buildSkill(title: 'Biotechnology', category: 'Science', emoji: '🧫', basics: 'DNA · Enzymes · Fermentation', core: 'PCR · Cloning · Recombinant DNA', advanced: 'CRISPR · Biopharma · Bioinformatics'),
        _buildSkill(title: 'Genetics', category: 'Science', emoji: '🧬', basics: 'Genes · Chromosomes · Mendel Laws', core: 'DNA Replication · Mutations · Inheritance', advanced: 'Gene Expression · Epigenetics · Genomics'),
        _buildSkill(title: 'Human Anatomy', category: 'Science', emoji: '🫀', basics: 'Skeletal · Muscular · Organs', core: 'Circulatory · Nervous · Digestive Systems', advanced: 'Neuroanatomy · Endocrine · Homeostasis'),
        _buildSkill(title: 'Microbiology', category: 'Science', emoji: '🦠', basics: 'Bacteria · Viruses · Fungi', core: 'Microscopy · Staining · Culture Media', advanced: 'Pathogenesis · Antibiotics · Virology'),
        _buildSkill(title: 'Space Science', category: 'Science', emoji: '🚀', basics: 'Orbits · Satellites · Rockets', core: 'Propulsion · Space Stations · Rovers', advanced: 'Deep Space Probes · Astrodynamics · James Webb'),
      ],
    ),

    // 6. English & Communication (10 subjects)
    SkillCategoryData(
      title: 'English & Communication',
      skills: [
        _buildSkill(title: 'English Grammar', category: 'English & Communication', emoji: '📝', basics: 'Parts of Speech · Tenses · Articles', core: 'Active/Passive · Prepositions · Clauses', advanced: 'Conditionals · Modifiers · Error Spotting'),
        _buildSkill(title: 'Vocabulary', category: 'English & Communication', emoji: '📖', basics: 'Root Words · Synonyms · Antonyms', core: 'Idioms · Phrasal Verbs · Collocations', advanced: 'Academic Lexicon · Nuance · Etymology'),
        _buildSkill(title: 'Sentence Formation', category: 'English & Communication', emoji: '✍️', basics: 'Subject-Verb · Word Order · Punctuation', core: 'Compound & Complex · Connectors · Clarity', advanced: 'Parallelism · Concise Style · Synthesis'),
        _buildSkill(title: 'Reading Comprehension', category: 'English & Communication', emoji: '👀', basics: 'Main Idea · Skimming · Scanning', core: 'Inference · Tone · Context Clues', advanced: 'Critical Analysis · Arguments · Dense Passages'),
        _buildSkill(title: 'Communication Skills', category: 'English & Communication', emoji: '💬', basics: 'Active Listening · Clarity · Body Language', core: 'Feedback · Empathy · Public Speaking', advanced: 'Persuasion · Conflict Resolution · Storytelling'),
        _buildSkill(title: 'Spoken English', category: 'English & Communication', emoji: '🗣️', basics: 'Pronunciation · Everyday Phrases · Greetings', core: 'Fluency · Intonation · Conversations', advanced: 'Debates · Impromptu Speaking · Accent Neutrality'),
        _buildSkill(title: 'Writing Skills', category: 'English & Communication', emoji: '🖋️', basics: 'Paragraphs · Emails · Summaries', core: 'Essays · Reports · Storytelling', advanced: 'Technical Writing · Editing · Persuasive Copy'),
        _buildSkill(title: 'Professional Communication', category: 'English & Communication', emoji: '🤝', basics: 'Meeting Etiquette · Formal Emails · Slack', core: 'Presentations · Stakeholder Updates · Proposals', advanced: 'Executive Summaries · Negotiation · Leadership'),
        _buildSkill(title: 'Business English', category: 'English & Communication', emoji: '💼', basics: 'Office Vocabulary · Calls · Scheduling', core: 'Client Emails · Minutes · Reports', advanced: 'Pitches · Contracts · Cross-Cultural Comms'),
        _buildSkill(title: 'Interview Communication', category: 'English & Communication', emoji: '🎤', basics: 'Self-Introduction · Strengths · Body Language', core: 'STAR Method · Behavioral Answers · Questions', advanced: 'Salary Negotiation · Case Discussions · Follow-up'),
      ],
    ),

    // 7. Aptitude & Reasoning (12 subjects)
    SkillCategoryData(
      title: 'Aptitude & Reasoning',
      skills: [
        _buildSkill(title: 'Quantitative Aptitude', category: 'Aptitude & Reasoning', emoji: '🔢', basics: 'Percentages · Profit & Loss · Averages', core: 'Time & Work · Speed & Distance · Ratios', advanced: 'Mixtures · Permutations · Compound Interest'),
        _buildSkill(title: 'Logical Reasoning', category: 'Aptitude & Reasoning', emoji: '🧩', basics: 'Analogies · Odd One Out · Sequences', core: 'Syllogisms · Assumptions · Conclusions', advanced: 'Critical Reasoning · Course of Action · Arguments'),
        _buildSkill(title: 'Verbal Ability', category: 'Aptitude & Reasoning', emoji: '📚', basics: 'Synonyms · Antonyms · Spellings', core: 'Para Jumbles · Cloze Test · Sentence Correction', advanced: 'Critical Passages · Tone · Verbal Logic'),
        _buildSkill(title: 'Number Series', category: 'Aptitude & Reasoning', emoji: '🔎', basics: 'Arithmetic · Geometric · Differences', core: 'Squares & Cubes · Alternating Series · Primes', advanced: 'Mixed Operations · Wrong Term · Multi-level'),
        _buildSkill(title: 'Puzzles', category: 'Aptitude & Reasoning', emoji: '♟️', basics: 'Grid Puzzles · Ordering · Rankings', core: 'Floor & Box · Scheduling · Comparisons', advanced: 'Multi-variable · Constraint Logic · Blood + Grid'),
        _buildSkill(title: 'Data Interpretation', category: 'Aptitude & Reasoning', emoji: '📈', basics: 'Tables · Bar Charts · Pie Charts', core: 'Line Graphs · Percentages · Ratios', advanced: 'Caselets · Mixed Charts · Data Sufficiency'),
        _buildSkill(title: 'Blood Relations', category: 'Aptitude & Reasoning', emoji: '👨‍👩‍👧‍👦', basics: 'Family Tree · Generations · Terms', core: 'Pointing Problems · Coded Relations · Paternal/Maternal', advanced: 'Multi-generation · Mixed Clues · Puzzle Trees'),
        _buildSkill(title: 'Coding-Decoding', category: 'Aptitude & Reasoning', emoji: '🔐', basics: 'Letter Shift · Reverse Alphabet · Positions', core: 'Number Coding · Symbol Substitution · Words', advanced: 'New Pattern Coding · Conditional Rules · Matrix'),
        _buildSkill(title: 'Direction Sense', category: 'Aptitude & Reasoning', emoji: '🧭', basics: 'Cardinal Directions · Left/Right Turns', core: 'Shortest Distance · Pythagoras · Shadows', advanced: 'Coded Directions · Relative Positions · Angles'),
        _buildSkill(title: 'Non-Verbal Reasoning', category: 'Aptitude & Reasoning', emoji: '🔷', basics: 'Mirror Images · Water Images · Patterns', core: 'Paper Folding · Embedded Figures · Rotation', advanced: 'Cube & Dice · Figure Series · Spatial Matrices'),
        _buildSkill(title: 'Seating Arrangement', category: 'Aptitude & Reasoning', emoji: '💺', basics: 'Linear Row · Left/Right Facing · Neighbors', core: 'Circular Table · Facing Center/Out · Two Rows', advanced: 'Square/Hexagon · Vacant Seats · Dual Attributes'),
        _buildSkill(title: 'Analytical Reasoning', category: 'Aptitude & Reasoning', emoji: '🧠', basics: 'Grouping · Selection · Conditions', core: 'Cause & Effect · Statement-Inference · Networks', advanced: 'Decision Making · Complex Constraints · Games'),
      ],
    ),

    // 8. Business & Finance (12 subjects)
    SkillCategoryData(
      title: 'Business & Finance',
      skills: [
        _buildSkill(title: 'Entrepreneurship', category: 'Business & Finance', emoji: '🚀', basics: 'Ideation · Problem-Solution · MVP', core: 'Business Model · Pitch Deck · Customer Discovery', advanced: 'Unit Economics · Fundraising · Scaling'),
        _buildSkill(title: 'Marketing', category: 'Business & Finance', emoji: '📣', basics: '4Ps · Target Audience · Positioning', core: 'Branding · Funnels · Market Research', advanced: 'Growth Strategy · Pricing · Go-to-Market'),
        _buildSkill(title: 'Economics', category: 'Business & Finance', emoji: '⚖️', basics: 'Supply & Demand · Scarcity · Opportunity Cost', core: 'Microeconomics · GDP · Inflation & Markets', advanced: 'Monetary Policy · Fiscal Policy · Game Theory'),
        _buildSkill(title: 'Financial Literacy', category: 'Business & Finance', emoji: '💵', basics: 'Budgeting · Saving · Emergency Fund', core: 'Credit Score · Loans · Taxes & Insurance', advanced: 'Retirement Planning · Inflation Hedge · Wealth'),
        _buildSkill(title: 'Business Management', category: 'Business & Finance', emoji: '🏢', basics: 'Planning · Organizing · Leadership', core: 'Operations · KPIs · Team Dynamics', advanced: 'Strategy · Change Management · Governance'),
        _buildSkill(title: 'Digital Marketing', category: 'Business & Finance', emoji: '📱', basics: 'SEO · Social Media · Content', core: 'Google Ads · Email Funnels · Analytics', advanced: 'CRO · Attribution · Performance Scaling'),
        _buildSkill(title: 'Human Resource Management', category: 'Business & Finance', emoji: '👥', basics: 'Hiring · Onboarding · Job Descriptions', core: 'Performance Reviews · Payroll · Culture', advanced: 'Retention · Labor Law · Org Design'),
        _buildSkill(title: 'Accounting', category: 'Business & Finance', emoji: '🧾', basics: 'Debits & Credits · Ledger · Assets/Liabilities', core: 'Balance Sheet · P&L · Cash Flow', advanced: 'Ratio Analysis · Depreciation · Auditing'),
        _buildSkill(title: 'Financial Management', category: 'Business & Finance', emoji: '🏦', basics: 'Time Value of Money · Working Capital', core: 'NPV · IRR · Cost of Capital', advanced: 'Capital Structure · Risk Management · Valuation'),
        _buildSkill(title: 'Project Management', category: 'Business & Finance', emoji: '📋', basics: 'Scope · Timeline · Milestones', core: 'Agile/Scrum · Kanban · Risk Register', advanced: 'Critical Path · Stakeholder Mgmt · Earned Value'),
        _buildSkill(title: 'Business Analytics', category: 'Business & Finance', emoji: '📊', basics: 'KPIs · Excel/Sheets · Data Cleaning', core: 'SQL · Dashboards · Cohort Analysis', advanced: 'Forecasting · A/B Testing · Prescriptive Models'),
        _buildSkill(title: 'Investment Basics', category: 'Business & Finance', emoji: '📈', basics: 'Stocks · Bonds · Mutual Funds', core: 'Index Funds · Compounding · Diversification', advanced: 'Asset Allocation · Risk/Return · Portfolio Review'),
      ],
    ),
  ];
}

class ActiveRoadmapManager {
  static final ValueNotifier<SkillItem?> activeSkillNotifier =
      ValueNotifier<SkillItem?>(
    SkillRepository.categories.first.skills.firstWhere(
      (s) => s.title == 'Flutter Developer',
      orElse: () => SkillRepository.categories.first.skills.first,
    ),
  );

  static void setActiveSkill(SkillItem skill) {
    activeSkillNotifier.value = skill;
  }
}
