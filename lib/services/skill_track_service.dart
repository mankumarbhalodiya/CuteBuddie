import 'package:flutter/material.dart';
import '../models/course_roadmap.dart';
import '../models/skill_track_option.dart';
import 'course_tracking_service.dart';

class SkillTrackService {
  SkillTrackService._();
  static final SkillTrackService instance = SkillTrackService._();

  List<SkillTrackOption> getTracksForSkill(String skillTitle) {
    final lower = skillTitle.toLowerCase().trim();

    if (lower.contains('python')) {
      return _pythonTracks;
    } else if (lower.contains('flutter') || lower.contains('dart')) {
      return _flutterTracks;
    } else if (lower.contains('java') && !lower.contains('script')) {
      return _javaTracks;
    } else if (lower.contains('javascript') || lower.contains('typescript') || lower.contains('node')) {
      return _javascriptTracks;
    } else if (lower.contains('c++') || lower.contains('cpp')) {
      return _cppTracks;
    } else if (lower.contains('frontend') || lower.contains('web developer')) {
      return _frontendTracks;
    } else if (lower.contains('backend')) {
      return _backendTracks;
    } else if (lower.contains('full stack')) {
      return _fullStackTracks;
    } else if (lower.contains('android') || lower.contains('kotlin')) {
      return _androidTracks;
    } else if (lower.contains('ios') || lower.contains('swift')) {
      return _iosTracks;
    } else if (lower.contains('data') || lower.contains('ai') || lower.contains('machine learning')) {
      return _dataScienceTracks;
    } else if (lower.contains('devops') || lower.contains('cloud')) {
      return _devopsTracks;
    } else if (lower.contains('design') || lower.contains('ui') || lower.contains('ux')) {
      return _uiUxTracks;
    } else if (lower.contains('security') || lower.contains('cyber')) {
      return _cyberSecurityTracks;
    } else {
      return _buildGenericTracks(skillTitle);
    }
  }

  void enrollInTrack({
    required SkillTrackOption track,
    required String parentSkillTitle,
    VoidCallback? onSuccess,
  }) {
    final phases = track.stages.map((st) {
      return RoadmapPhase(
        number: st.stageNumber,
        title: 'Phase ${st.stageNumber}: ${st.title}',
        description: st.description,
        topics: st.nodes.map((n) => n.title).toList(),
        estimatedHours: 14,
      );
    }).toList();

    final course = EnrolledCourse(
      id: track.id,
      title: track.title,
      languageName: parentSkillTitle,
      category: track.targetRole,
      description: track.description,
      difficulty: track.difficultyLevel,
      totalEstimatedHours: track.stages.length * 14,
      enrolledAt: DateTime.now(),
      phases: phases,
      completedPhaseIndices: {0}, // First milestone unlocked upon enrollment
      isActive: true,
    );

    CourseTrackingService.instance.enrollCustomCourse(course);
    onSuccess?.call();
  }

  // =========================================================================
  // 1. PYTHON TRACKS (roadmap.sh style)
  // =========================================================================
  static final List<SkillTrackOption> _pythonTracks = [
    SkillTrackOption(
      id: 'python_core',
      title: 'Python Language Fundamentals (Only Learn Python)',
      subtitle: 'Pure language syntax, data structures, algorithms & automation',
      badge: 'Core Specialist',
      description: 'Master pure Python from syntax and memory semantics to object-oriented programming, iterators, generators, and script automation.',
      icon: Icons.code_rounded,
      estimatedDuration: '6-8 Weeks',
      difficultyLevel: 'Beginner to Intermediate',
      targetRole: 'Python Programmer & Automation Engineer',
      careerOutcomes: [
        'Write clean, idiomatic PEP 8 Python scripts',
        'Master functional programming, lambdas & comprehensions',
        'Implement robust OOP design patterns & custom exceptions',
        'Automate web scraping, file processing & CLI tools',
      ],
      stages: const [
        TrackStage(
          stageNumber: 1,
          title: 'Syntax & Language Basics',
          description: 'Variables, primitive data types, arithmetic & dynamic typing model.',
          estimatedDuration: '1-2 Weeks',
          nodes: [
            TrackTopicNode(
              title: 'Variables & Data Types',
              description: 'Integers, floats, booleans, strings, and type casting in Python.',
              isRecommended: true,
              subtopics: ['Numeric Types', 'String Formatting (f-strings)', 'Dynamic Typing & type()'],
              officialDocUrl: 'https://docs.python.org/3/tutorial/introduction.html',
            ),
            TrackTopicNode(
              title: 'Control Flow & Logic',
              description: 'Conditionals (if/elif/else), ternary operators, and structural pattern matching.',
              isRecommended: true,
              subtopics: ['If-Else Trees', 'match-case (Python 3.10+)', 'Logical Operators (and, or, not)'],
            ),
            TrackTopicNode(
              title: 'Loops & Iteration',
              description: 'For and while loops, break, continue, else-block on loops, and enumerate().',
              isRecommended: true,
              subtopics: ['For in range()', 'While Loops', 'enumerate() & zip()', 'Loop Else Clauses'],
            ),
          ],
        ),
        TrackStage(
          stageNumber: 2,
          title: 'Built-in Data Structures',
          description: 'Deep dive into lists, dictionaries, sets, tuples, and memory mutability.',
          estimatedDuration: '1-2 Weeks',
          nodes: [
            TrackTopicNode(
              title: 'Lists & List Comprehensions',
              description: 'Mutable sequences, slicing syntax [start:stop:step], and comprehension filtering.',
              isRecommended: true,
              subtopics: ['Append/Extend/Pop', 'Slice Notation', 'List Comprehensions', 'Sorting & key functions'],
            ),
            TrackTopicNode(
              title: 'Dictionaries & Sets',
              description: 'Hash tables in Python, key-value lookup, set uniqueness, and set operations.',
              isRecommended: true,
              subtopics: ['Dict Comprehensions', 'dict.get() & setdefault()', 'Set Union/Intersection', 'Hashability'],
            ),
            TrackTopicNode(
              title: 'Tuples & Packing/Unpacking',
              description: 'Immutable sequences, multiple assignment, and positional unpacking.',
              isRecommended: false,
              subtopics: ['Named Tuples (collections.namedtuple)', 'Extended Unpacking (*rest)', 'Immutability'],
            ),
          ],
        ),
        TrackStage(
          stageNumber: 3,
          title: 'Functions & Functional Python',
          description: 'First-class functions, closures, argument packing, and functional paradigms.',
          estimatedDuration: '1-2 Weeks',
          nodes: [
            TrackTopicNode(
              title: 'Function Signatures & Arguments',
              description: 'Positional-only, keyword-only, *args and **kwargs parameter packing.',
              isRecommended: true,
              subtopics: ['*args and **kwargs', 'Keyword-Only Arguments (*)', 'Default Mutable Arg Gotchas'],
            ),
            TrackTopicNode(
              title: 'Scopes & Closures',
              description: 'Local, Enclosing, Global, Built-in (LEGB) scoping rules and closures.',
              isRecommended: true,
              subtopics: ['LEGB Scoping Rule', 'global and nonlocal keywords', 'Closure Factory Functions'],
            ),
            TrackTopicNode(
              title: 'Lambda & Higher-Order Functions',
              description: 'Anonymous functions, map, filter, sorted, and functools.reduce.',
              isRecommended: false,
              subtopics: ['lambda expressions', 'map() & filter()', 'functools.partial'],
            ),
          ],
        ),
        TrackStage(
          stageNumber: 4,
          title: 'Object-Oriented Programming (OOP)',
          description: 'Classes, encapsulation, inheritance, polymorphism, and dunder magic methods.',
          estimatedDuration: '1-2 Weeks',
          nodes: [
            TrackTopicNode(
              title: 'Classes, Objects & __init__',
              description: 'Instantiation, instance attributes, self reference, and constructor logic.',
              isRecommended: true,
              subtopics: ['Class vs Instance Attributes', '__init__ vs __new__', 'Property Decorators (@property)'],
            ),
            TrackTopicNode(
              title: 'Inheritance & Mixins',
              description: 'Single and multiple inheritance, method resolution order (MRO), and super().',
              isRecommended: true,
              subtopics: ['super() calls', 'Method Resolution Order (MRO)', 'Abstract Base Classes (abc)'],
            ),
            TrackTopicNode(
              title: 'Dunder (Magic) Methods',
              description: 'Operator overloading, string representation, iteration protocols, and context.',
              isRecommended: true,
              subtopics: ['__str__ and __repr__', '__len__ & __getitem__', '__eq__ and __hash__', 'Dataclasses (@dataclass)'],
            ),
          ],
        ),
        TrackStage(
          stageNumber: 5,
          title: 'Advanced Language Metaprogramming',
          description: 'Decorators, generators, custom iterators, and context managers.',
          estimatedDuration: '2 Weeks',
          nodes: [
            TrackTopicNode(
              title: 'Decorators & Wrappers',
              description: 'Function decorators, decorator factories with arguments, and functools.wraps.',
              isRecommended: true,
              subtopics: ['Function Decorators', 'Class Decorators', 'functools.wraps', 'Memoization & Timing Decorators'],
            ),
            TrackTopicNode(
              title: 'Generators & Iterators (yield)',
              description: 'Lazy evaluation, generator expressions, send(), and memory-efficient streaming.',
              isRecommended: true,
              subtopics: ['yield statement', 'Generator Expressions', 'itertools Module', 'StopIteration Protocol'],
            ),
            TrackTopicNode(
              title: 'Context Managers (with statement)',
              description: 'Resource management, __enter__ and __exit__, and contextlib.contextmanager.',
              isRecommended: true,
              subtopics: ['__enter__ and __exit__', 'contextlib utility', 'Safe File & Network handling'],
            ),
          ],
        ),
        TrackStage(
          stageNumber: 6,
          title: 'Testing, Virtual Environments & Packaging',
          description: 'Professional development workflows, pytest test suites, and virtual environments.',
          estimatedDuration: '1-2 Weeks',
          nodes: [
            TrackTopicNode(
              title: 'Testing with PyTest',
              description: 'Unit testing, assertions, test fixtures, parameterized tests, and mocking.',
              isRecommended: true,
              subtopics: ['PyTest Fixtures', '@pytest.mark.parametrize', 'unittest.mock', 'Coverage Reporting'],
            ),
            TrackTopicNode(
              title: 'Virtual Envs & Package Tools (uv / poetry)',
              description: 'Dependency isolation, requirements.txt, pyproject.toml, and modern package managers.',
              isRecommended: true,
              subtopics: ['venv & uv', 'Poetry / Pipenv', 'pyproject.toml Configuration', 'Wheel Packaging'],
            ),
          ],
        ),
      ],
    ),
    SkillTrackOption(
      id: 'python_backend',
      title: 'Python Backend Developer',
      subtitle: 'Build high-throughput REST & GraphQL APIs, microservices & databases',
      badge: 'Web & APIs',
      description: 'Comprehensive roadmap for backend software engineers: FastAPI, Django, asynchronous I/O, PostgreSQL with SQLAlchemy, Redis caching, and Docker deployment.',
      icon: Icons.dns_rounded,
      estimatedDuration: '10-14 Weeks',
      difficultyLevel: 'Intermediate to Advanced',
      targetRole: 'Backend Software Engineer',
      careerOutcomes: [
        'Design scalable RESTful microservices with FastAPI & Pydantic',
        'Model relational databases & manage migrations with Alembic',
        'Implement Redis caching & Celery background workers',
        'Containerize web services with Docker & deploy to production',
      ],
      stages: const [
        TrackStage(
          stageNumber: 1,
          title: 'Asynchronous Python & Type Annotations',
          description: 'Asyncio event loops, coroutines, type hints, and schema validation.',
          estimatedDuration: '2 Weeks',
          nodes: [
            TrackTopicNode(
              title: 'Asyncio & Coroutines (async/await)',
              description: 'Event loop architecture, non-blocking I/O, asyncio.gather(), and task cancellation.',
              isRecommended: true,
              subtopics: ['async/await Syntax', 'Event Loop', 'asyncio.gather', 'Async Context Managers'],
            ),
            TrackTopicNode(
              title: 'Pydantic & Type Annotations',
              description: 'Data parsing, strict type validation, custom field validators, and JSON schemas.',
              isRecommended: true,
              subtopics: ['BaseModel Schemas', 'Field Validators', 'Settings Management', 'Serialization'],
            ),
          ],
        ),
        TrackStage(
          stageNumber: 2,
          title: 'Modern API Frameworks (FastAPI / Django)',
          description: 'Routing, middleware, request lifecycle, dependency injection, and documentation.',
          estimatedDuration: '3 Weeks',
          nodes: [
            TrackTopicNode(
              title: 'FastAPI Production Architecture',
              description: 'Dependency Injection (Depends), APIRouter modularization, and Swagger UI.',
              isRecommended: true,
              subtopics: ['Depends() DI Pattern', 'APIRouter', 'Path & Query Parameters', 'OpenAPI & Swagger'],
            ),
            TrackTopicNode(
              title: 'Django & Django REST Framework (DRF)',
              description: 'Batteries-included backend: ORM, admin dashboard, serializer validation, and viewsets.',
              isRecommended: false,
              subtopics: ['ModelSerializers', 'Generic ViewSets', 'Django Admin', 'Django Signals'],
            ),
          ],
        ),
        TrackStage(
          stageNumber: 3,
          title: 'Databases & Asynchronous ORM',
          description: 'PostgreSQL relational schemas, SQLAlchemy 2.0 async sessions, and Alembic migrations.',
          estimatedDuration: '2-3 Weeks',
          nodes: [
            TrackTopicNode(
              title: 'PostgreSQL & Schema Architecture',
              description: 'Indexes, foreign keys, constraints, transactions, and ACID guarantees.',
              isRecommended: true,
              subtopics: ['B-Tree Indexes', 'Foreign Keys & Cascades', 'Transactions & Locks', 'EXPLAIN ANALYZE'],
            ),
            TrackTopicNode(
              title: 'SQLAlchemy 2.0 & Alembic Migrations',
              description: 'Async sessions, mapped relations, eager vs lazy loading, and schema revisions.',
              isRecommended: true,
              subtopics: ['AsyncSession', 'select() & join() queries', 'Alembic upgrade/downgrade', 'Connection Pooling'],
            ),
          ],
        ),
        TrackStage(
          stageNumber: 4,
          title: 'Caching, Queues & Background Tasks',
          description: 'High-speed caching with Redis and distributed background workers with Celery.',
          estimatedDuration: '2 Weeks',
          nodes: [
            TrackTopicNode(
              title: 'Redis Caching & Key-Value Store',
              description: 'Cache-aside pattern, TTL expiration, session stores, and distributed locking.',
              isRecommended: true,
              subtopics: ['Cache-aside Pattern', 'TTL & Eviction Policies', 'Redis Pub/Sub', 'Rate Limiting'],
            ),
            TrackTopicNode(
              title: 'Celery & Asynchronous Task Workers',
              description: 'Offloading long-running jobs (emails, exports, processing) via message brokers.',
              isRecommended: true,
              subtopics: ['Task Decorators', 'RabbitMQ / Redis Broker', 'Celery Beat Scheduler', 'Error Retries'],
            ),
          ],
        ),
        TrackStage(
          stageNumber: 5,
          title: 'Authentication & Security Best Practices',
          description: 'JWT token lifecycle, OAuth2 protocols, CORS policies, and vulnerability prevention.',
          estimatedDuration: '2 Weeks',
          nodes: [
            TrackTopicNode(
              title: 'JWT & OAuth2 Authentication',
              description: 'Access & refresh tokens, password hashing with Argon2/bcrypt, and role-based access.',
              isRecommended: true,
              subtopics: ['JWT Signing & Expiration', 'OAuth2 Bearer Flow', 'Argon2 Password Hashing', 'Role-Based Access (RBAC)'],
            ),
            TrackTopicNode(
              title: 'Security Auditing & Hardening',
              description: 'OWASP Top 10 defenses, CORS configuration, CSRF prevention, and SQL injection safety.',
              isRecommended: true,
              subtopics: ['CORS Middleware', 'SQL Injection Immunity', 'Rate Limiting', 'Secret Management (.env)'],
            ),
          ],
        ),
        TrackStage(
          stageNumber: 6,
          title: 'Docker, CI/CD & Cloud Deployment',
          description: 'Containerization, automated GitHub Actions pipelines, and cloud hosting.',
          estimatedDuration: '2 Weeks',
          nodes: [
            TrackTopicNode(
              title: 'Docker & Multi-Stage Builds',
              description: 'Writing minimal production Dockerfiles, non-root users, and Docker Compose.',
              isRecommended: true,
              subtopics: ['Multi-stage Dockerfile', 'Docker Compose Networking', 'Gunicorn/Uvicorn Workers', 'Health Checks'],
            ),
            TrackTopicNode(
              title: 'CI/CD & Cloud Production (AWS / GCP)',
              description: 'Automated test workflows with GitHub Actions and deployment to container platforms.',
              isRecommended: true,
              subtopics: ['GitHub Actions Pipeline', 'AWS ECS / GCP Cloud Run', 'Environment Variables', 'Nginx Reverse Proxy'],
            ),
          ],
        ),
      ],
    ),
    SkillTrackOption(
      id: 'python_ai_data',
      title: 'Python Data Science & AI/ML Engineer',
      subtitle: 'Analyze datasets, train machine learning models & deploy generative AI pipelines',
      badge: 'Data & AI',
      description: 'Master data analysis, statistical modeling, machine learning with Scikit-learn, deep learning with PyTorch, and generative AI with vector databases and LangChain.',
      icon: Icons.psychology_rounded,
      estimatedDuration: '12-16 Weeks',
      difficultyLevel: 'Intermediate to Advanced',
      targetRole: 'Data Scientist / Machine Learning Engineer',
      careerOutcomes: [
        'Wrangle, clean & analyze datasets using Pandas & NumPy',
        'Train, cross-validate & tune machine learning models',
        'Build neural networks with PyTorch',
        'Develop production RAG & LLM agent pipelines',
      ],
      stages: const [
        TrackStage(
          stageNumber: 1,
          title: 'NumPy & Scientific Array Computing',
          description: 'N-dimensional arrays, vectorized operations, linear algebra, and broadcasting.',
          estimatedDuration: '2 Weeks',
          nodes: [
            TrackTopicNode(
              title: 'NumPy Arrays & Vectorization',
              description: 'Memory layout, vectorized operations vs Python loops, and broadcasting rules.',
              isRecommended: true,
              subtopics: ['ndarray Creation', 'Broadcasting Arithmetic', 'Matrix Multiplication (@)', 'Boolean Masking'],
            ),
            TrackTopicNode(
              title: 'Linear Algebra & Statistics Basics',
              description: 'Dot products, eigenvalues, mean, variance, covariance, and standard deviation.',
              isRecommended: true,
              subtopics: ['np.linalg Operations', 'Statistical Aggregations', 'Normal Distribution & Z-Score'],
            ),
          ],
        ),
        TrackStage(
          stageNumber: 2,
          title: 'Pandas Data Wrangling & Visualization',
          description: 'DataFrames, missing data handling, group-by aggregations, and data visualization.',
          estimatedDuration: '2-3 Weeks',
          nodes: [
            TrackTopicNode(
              title: 'Pandas DataFrames & Manipulation',
              description: 'Indexing with .loc and .iloc, handling null values, merging, and reshaping.',
              isRecommended: true,
              subtopics: ['.loc & .iloc Indexing', 'Missing Values (fillna/dropna)', 'groupby() & aggregate()', 'pivot_table & melt'],
            ),
            TrackTopicNode(
              title: 'Visualization with Matplotlib & Seaborn',
              description: 'Histograms, scatter plots, heatmaps, box plots, and exploratory data analysis (EDA).',
              isRecommended: true,
              subtopics: ['Subplots & Canvas', 'Correlation Heatmaps', 'Pairplots', 'Distribution Curves'],
            ),
          ],
        ),
        TrackStage(
          stageNumber: 3,
          title: 'Classical Machine Learning (Scikit-Learn)',
          description: 'Supervised, unsupervised algorithms, hyperparameter tuning, and model validation.',
          estimatedDuration: '3 Weeks',
          nodes: [
            TrackTopicNode(
              title: 'Supervised Learning Algorithms',
              description: 'Linear/Logistic regression, decision trees, random forests, and gradient boosting.',
              isRecommended: true,
              subtopics: ['Linear & Logistic Regression', 'Random Forest Classifier', 'XGBoost / LightGBM', 'Feature Importance'],
            ),
            TrackTopicNode(
              title: 'Pipelines & Model Evaluation',
              description: 'Cross-validation, train-test splits, ROC-AUC, precision/recall, and GridSearchCV.',
              isRecommended: true,
              subtopics: ['k-fold Cross Validation', 'sklearn Pipeline', 'GridSearchCV & RandomSearch', 'Confusion Matrix & F1 Score'],
            ),
          ],
        ),
        TrackStage(
          stageNumber: 4,
          title: 'Deep Learning with PyTorch',
          description: 'Tensors, autograd differentiation, neural network modules, and backpropagation.',
          estimatedDuration: '3 Weeks',
          nodes: [
            TrackTopicNode(
              title: 'PyTorch Tensors & Autograd',
              description: 'GPU acceleration with CUDA, automatic differentiation, and computation graphs.',
              isRecommended: true,
              subtopics: ['torch.Tensor & Devices', 'autograd.backward()', 'Dataset & DataLoader', 'Custom Loss Functions'],
            ),
            TrackTopicNode(
              title: 'Building Neural Networks (nn.Module)',
              description: 'Multi-layer perceptrons, convolutional layers (CNNs), activation functions, and optimizers.',
              isRecommended: true,
              subtopics: ['nn.Module Subclassing', 'ReLU / Softmax Activations', 'Adam / SGD Optimizers', 'Training Loop & Epochs'],
            ),
          ],
        ),
        TrackStage(
          stageNumber: 5,
          title: 'Generative AI, LLMs & Vector Databases',
          description: 'Transformer architecture, LangChain, vector embeddings, and RAG pipelines.',
          estimatedDuration: '3 Weeks',
          nodes: [
            TrackTopicNode(
              title: 'Vector Embeddings & Vector Databases',
              description: 'Text embeddings, cosine similarity search, ChromaDB, and Pinecone.',
              isRecommended: true,
              subtopics: ['Sentence Transformers', 'ChromaDB / Qdrant', 'Cosine Similarity', 'Chunking Strategies'],
            ),
            TrackTopicNode(
              title: 'Retrieval-Augmented Generation (RAG)',
              description: 'Building context-aware LLM agents with LangChain and LlamaIndex.',
              isRecommended: true,
              subtopics: ['LangChain Expression Language', 'Prompt Engineering', 'RAG Retrieval Pipeline', 'Hallucination Mitigation'],
            ),
          ],
        ),
        TrackStage(
          stageNumber: 6,
          title: 'MLOps, Model Serving & Deployment',
          description: 'Packaging trained models, FastAPI inference endpoints, and Docker deployment.',
          estimatedDuration: '2 Weeks',
          nodes: [
            TrackTopicNode(
              title: 'Model Serialization & FastAPI Serving',
              description: 'Saving models with ONNX / Joblib, low-latency prediction endpoints with FastAPI.',
              isRecommended: true,
              subtopics: ['Joblib / ONNX Export', 'Batch Prediction Endpoints', 'Pydantic Payload Validation', 'Inference Benchmarking'],
            ),
            TrackTopicNode(
              title: 'Containerization & Cloud Serving',
              description: 'Dockerizing AI microservices and deploying models to cloud infrastructure.',
              isRecommended: true,
              subtopics: ['CUDA Docker Images', 'Model Registry', 'Latency & Memory Optimization', 'Cloud Run / EC2 Deploy'],
            ),
          ],
        ),
      ],
    ),
  ];

  // =========================================================================
  // 2. FLUTTER / DART TRACKS
  // =========================================================================
  static final List<SkillTrackOption> _flutterTracks = [
    SkillTrackOption(
      id: 'flutter_ui',
      title: 'Flutter UI & Core Layout Mastery',
      subtitle: 'Widgets, layout trees, responsive design & 60fps animations',
      badge: 'UI Specialist',
      description: 'Master Flutter rendering tree, custom widgets, advanced implicit and explicit animations, custom painters, and pixel-perfect design systems.',
      icon: Icons.palette_rounded,
      estimatedDuration: '6-8 Weeks',
      difficultyLevel: 'Beginner to Intermediate',
      targetRole: 'Flutter UI Specialist / Mobile Designer',
      careerOutcomes: ['Build custom animated widgets', 'Implement responsive layouts', 'Master CustomPainter & Canvas'],
      stages: const [
        TrackStage(
          stageNumber: 1,
          title: 'Dart Core & Widget Architecture',
          description: 'Dart null safety, Stateless vs Stateful widgets, and build context.',
          estimatedDuration: '2 Weeks',
          nodes: [
            TrackTopicNode(title: 'Stateless vs Stateful Widgets', description: 'Widget lifecycle, setState, and element tree.', isRecommended: true),
            TrackTopicNode(title: 'Layout & Flexbox System', description: 'Column, Row, Stack, Wrap, and Expanded/Flexible widgets.', isRecommended: true),
          ],
        ),
        TrackStage(
          stageNumber: 2,
          title: 'Custom Animations & Micro-Interactions',
          description: 'AnimatedContainer, AnimationController, Tween, and Hero transitions.',
          estimatedDuration: '2 Weeks',
          nodes: [
            TrackTopicNode(title: 'Implicit Animations', description: 'AnimatedOpacity, AnimatedAlign, and AnimatedCrossFade.', isRecommended: true),
            TrackTopicNode(title: 'Explicit Animation Controllers', description: 'AnimationController, CurvedAnimation, and Tweens.', isRecommended: true),
          ],
        ),
        TrackStage(
          stageNumber: 3,
          title: 'Custom Painting & Design Systems',
          description: 'CustomPainter, Canvas API, Path drawing, and theme tokens.',
          estimatedDuration: '2 Weeks',
          nodes: [
            TrackTopicNode(title: 'Canvas & CustomPainter', description: 'Drawing custom bezier curves, rings, and graphs.', isRecommended: true),
            TrackTopicNode(title: 'Adaptive Theme System', description: 'ThemeData, Material 3 color schemes, and dark modes.', isRecommended: true),
          ],
        ),
      ],
    ),
    SkillTrackOption(
      id: 'flutter_mobile_eng',
      title: 'Mobile Application Engineer (Flutter & Riverpod)',
      subtitle: 'Production state management, offline caching, REST APIs & push notifications',
      badge: 'Mobile Engineer',
      description: 'Comprehensive mobile engineering: Riverpod state management, Clean Architecture, Dio REST networking, SQLite/Hive local storage, and app store deployment.',
      icon: Icons.phone_android_rounded,
      estimatedDuration: '10-12 Weeks',
      difficultyLevel: 'Intermediate to Advanced',
      targetRole: 'Senior Flutter Engineer',
      careerOutcomes: ['Architect clean mobile apps', 'Integrate complex REST APIs', 'Manage local persistence & caching'],
      stages: const [
        TrackStage(
          stageNumber: 1,
          title: 'State Management (Riverpod / Bloc)',
          description: 'Reactive state management, dependency providers, and immutable states.',
          estimatedDuration: '3 Weeks',
          nodes: [
            TrackTopicNode(title: 'Riverpod 2.0 & Notifiers', description: 'AsyncNotifier, AutoDispose, and family providers.', isRecommended: true),
            TrackTopicNode(title: 'Bloc & Cubit Pattern', description: 'Event-driven state streams and reactive emitters.', isRecommended: false),
          ],
        ),
        TrackStage(
          stageNumber: 2,
          title: 'Networking & Offline Persistence',
          description: 'Dio interceptors, JSON serialization, SQLite, and Hive caching.',
          estimatedDuration: '3 Weeks',
          nodes: [
            TrackTopicNode(title: 'Dio HTTP Client & Interceptors', description: 'Token refresh interceptors, logging, and error handling.', isRecommended: true),
            TrackTopicNode(title: 'Local Storage (Hive / Isar / SQLite)', description: 'NoSQL document caching and relational local storage.', isRecommended: true),
          ],
        ),
        TrackStage(
          stageNumber: 3,
          title: 'Platform Channels & Store Deployment',
          description: 'Method channels, push notifications, and App Store / Google Play publishing.',
          estimatedDuration: '3 Weeks',
          nodes: [
            TrackTopicNode(title: 'Push Notifications & Background Services', description: 'Firebase Cloud Messaging (FCM) & local alerts.', isRecommended: true),
            TrackTopicNode(title: 'App Store & Play Store Release', description: 'ProGuard, app bundles, signing keys, and compliance.', isRecommended: true),
          ],
        ),
      ],
    ),
    SkillTrackOption(
      id: 'flutter_fullstack',
      title: 'Full-Stack Flutter & Cloud Developer',
      subtitle: 'Multiplatform Web/Desktop, Firebase/Supabase backend & automated CI/CD',
      badge: 'Full Stack',
      description: 'Build end-to-end multiplatform applications: Web, macOS, Windows, Linux, Firebase Auth/Firestore, Supabase PostgreSQL backend, and Fastlane CI/CD.',
      icon: Icons.cloud_done_rounded,
      estimatedDuration: '12-14 Weeks',
      difficultyLevel: 'Advanced',
      targetRole: 'Full-Stack Mobile & Cloud Developer',
      careerOutcomes: ['Deploy multiplatform Flutter web & desktop', 'Integrate serverless backends', 'Automate CI/CD pipelines'],
      stages: const [
        TrackStage(
          stageNumber: 1,
          title: 'Serverless Backends (Firebase & Supabase)',
          description: 'Auth, real-time database listeners, security rules, and edge storage.',
          estimatedDuration: '3 Weeks',
          nodes: [
            TrackTopicNode(title: 'Supabase PostgreSQL & Row Level Security', description: 'Realtime database, Edge Functions, and SQL auth.', isRecommended: true),
            TrackTopicNode(title: 'Firebase Suite (Auth, Firestore, Cloud Functions)', description: 'NoSQL Firestore and serverless functions.', isRecommended: true),
          ],
        ),
        TrackStage(
          stageNumber: 2,
          title: 'Multiplatform (Web, macOS, Windows)',
          description: 'Responsive desktop layouts, window sizing, keyboard shortcuts, and web SEO.',
          estimatedDuration: '3 Weeks',
          nodes: [
            TrackTopicNode(title: 'Desktop Shell & Window Management', description: 'Custom desktop menus, titlebars, and system trays.', isRecommended: true),
            TrackTopicNode(title: 'Flutter Web Optimization', description: 'HTML vs CanvasKit renderers, routing, and PWA.', isRecommended: true),
          ],
        ),
        TrackStage(
          stageNumber: 3,
          title: 'CI/CD Automation with Fastlane',
          description: 'Automated testing, build signing, Fastlane match, and GitHub Actions.',
          estimatedDuration: '2 Weeks',
          nodes: [
            TrackTopicNode(title: 'Fastlane Automation', description: 'Automated screenshots, testflight uploads, and lane scripting.', isRecommended: true),
            TrackTopicNode(title: 'GitHub Actions Multiplatform Matrix', description: 'Automated building for Android, iOS, and Web.', isRecommended: true),
          ],
        ),
      ],
    ),
  ];

  // =========================================================================
  // 3. JAVA TRACKS
  // =========================================================================
  static final List<SkillTrackOption> _javaTracks = [
    SkillTrackOption(
      id: 'java_core',
      title: 'Core Java & JVM Internals (Only Learn Java)',
      subtitle: 'JVM architecture, memory model, concurrency & modern Java 17/21 features',
      badge: 'Core Specialist',
      description: 'Deep dive into pure Java: JVM bytecode execution, garbage collectors (G1, ZGC), Collections framework, multithreading, locks, and Virtual Threads.',
      icon: Icons.coffee_rounded,
      estimatedDuration: '8-10 Weeks',
      difficultyLevel: 'Beginner to Advanced',
      targetRole: 'Core Java Specialist',
      careerOutcomes: ['Master Collections & Generics', 'Understand JVM memory & Garbage Collection', 'Build concurrent systems'],
      stages: const [
        TrackStage(
          stageNumber: 1,
          title: 'Java OOP & Type System',
          description: 'Classes, records, sealed interfaces, pattern matching, and generics.',
          estimatedDuration: '2 Weeks',
          nodes: [
            TrackTopicNode(title: 'Generics & Type Erasure', description: 'Bounded wildcards (? extends / ? super) and invariance.', isRecommended: true),
            TrackTopicNode(title: 'Records & Sealed Classes (Java 17+)', description: 'Immutable records and algebraic data types.', isRecommended: true),
          ],
        ),
        TrackStage(
          stageNumber: 2,
          title: 'Collections & Streams API',
          description: 'List, Set, Map implementations, time complexity, and stream pipelines.',
          estimatedDuration: '2 Weeks',
          nodes: [
            TrackTopicNode(title: 'Collections Internal Mechanics', description: 'HashMap bucketing, collision handling, and TreeMap red-black trees.', isRecommended: true),
            TrackTopicNode(title: 'Streams & Functional Interfaces', description: 'Map, flatMap, reduce, collectors, and parallel streams.', isRecommended: true),
          ],
        ),
        TrackStage(
          stageNumber: 3,
          title: 'Multithreading & Concurrency',
          description: 'Thread pools, volatile memory, ReentrantLock, and Virtual Threads (Loom).',
          estimatedDuration: '3 Weeks',
          nodes: [
            TrackTopicNode(title: 'Java Memory Model & Volatile', description: 'Happens-before guarantee, atomic variables, and visibility.', isRecommended: true),
            TrackTopicNode(title: 'Virtual Threads (Project Loom)', description: 'Lightweight user-mode concurrency and structured task scopes.', isRecommended: true),
          ],
        ),
      ],
    ),
    SkillTrackOption(
      id: 'java_backend',
      title: 'Java Backend & Spring Boot Developer',
      subtitle: 'Spring Boot 3, Spring Security, Hibernate/JPA, Kafka & REST microservices',
      badge: 'Enterprise Backend',
      description: 'The standard enterprise backend stack: Spring Boot 3, Spring Data JPA, Hibernate, JWT Security, Apache Kafka event streaming, and PostgreSQL.',
      icon: Icons.layers_rounded,
      estimatedDuration: '12-14 Weeks',
      difficultyLevel: 'Intermediate to Advanced',
      targetRole: 'Spring Boot Backend Engineer',
      careerOutcomes: ['Develop robust REST microservices', 'Model databases with Hibernate', 'Stream events with Apache Kafka'],
      stages: const [
        TrackStage(
          stageNumber: 1,
          title: 'Spring Framework Core & Spring Boot 3',
          description: 'Dependency injection, Bean lifecycle, ApplicationContext, and auto-configuration.',
          estimatedDuration: '3 Weeks',
          nodes: [
            TrackTopicNode(title: 'IoC Container & Dependency Injection', description: '@Component, @Service, @Autowired, and configuration classes.', isRecommended: true),
            TrackTopicNode(title: 'Spring Boot Web REST Controllers', description: '@RestController, @RequestMapping, and exception handling.', isRecommended: true),
          ],
        ),
        TrackStage(
          stageNumber: 2,
          title: 'Data Persistence (Spring Data JPA & Hibernate)',
          description: 'Entity mappings, JPQL, transactional boundaries, and Flyway database migrations.',
          estimatedDuration: '3 Weeks',
          nodes: [
            TrackTopicNode(title: 'JPA Entities & Relationships', description: '@OneToMany, @ManyToMany, lazy loading, and N+1 query problem.', isRecommended: true),
            TrackTopicNode(title: 'Spring Data Repositories & Transactions', description: 'CrudRepository, JpaRepository, and @Transactional isolation.', isRecommended: true),
          ],
        ),
        TrackStage(
          stageNumber: 3,
          title: 'Spring Security & Event-Driven Kafka',
          description: 'OAuth2 / JWT filters, security context, and Kafka event publishing.',
          estimatedDuration: '3 Weeks',
          nodes: [
            TrackTopicNode(title: 'Spring Security 6 & JWT', description: 'SecurityFilterChain, user details service, and token validation.', isRecommended: true),
            TrackTopicNode(title: 'Apache Kafka Event Streaming', description: 'KafkaTemplate, @KafkaListener, topics, partitions, and consumer groups.', isRecommended: true),
          ],
        ),
      ],
    ),
    SkillTrackOption(
      id: 'java_cloud_architect',
      title: 'Enterprise Cloud & Microservices Architect',
      subtitle: 'Docker, Kubernetes, distributed tracing, GraalVM native image & AWS',
      badge: 'Systems Architect',
      description: 'Architecting fault-tolerant distributed enterprise systems: Docker containerization, Kubernetes orchestration, Micrometer monitoring, and GraalVM native compilation.',
      icon: Icons.cloud_circle_rounded,
      estimatedDuration: '12-16 Weeks',
      difficultyLevel: 'Advanced',
      targetRole: 'Enterprise Java Architect',
      careerOutcomes: ['Design distributed microservice architectures', 'Deploy to Kubernetes with Helm', 'Optimize JVM memory footprint'],
      stages: const [
        TrackStage(
          stageNumber: 1,
          title: 'Microservices & Service Discovery',
          description: 'API Gateways (Spring Cloud Gateway), service registry, and circuit breakers.',
          estimatedDuration: '3 Weeks',
          nodes: [
            TrackTopicNode(title: 'Spring Cloud Gateway & Resilience4j', description: 'Rate limiting, circuit breakers, and fallback methods.', isRecommended: true),
            TrackTopicNode(title: 'Distributed Tracing (OpenTelemetry & Zipkin)', description: 'Trace IDs, span propagation, and latency monitoring.', isRecommended: true),
          ],
        ),
        TrackStage(
          stageNumber: 2,
          title: 'Kubernetes & GraalVM Native Compilation',
          description: 'Quarkus / Spring Native images, Docker, and Kubernetes deployment manifests.',
          estimatedDuration: '3 Weeks',
          nodes: [
            TrackTopicNode(title: 'GraalVM Native Image Compilation', description: 'Instant startup time and minimal RAM usage.', isRecommended: true),
            TrackTopicNode(title: 'Kubernetes Deployments & ConfigMaps', description: 'Deployment YAMLs, services, secrets, and probes.', isRecommended: true),
          ],
        ),
      ],
    ),
  ];

  // =========================================================================
  // 4. JAVASCRIPT / TYPESCRIPT TRACKS
  // =========================================================================
  static final List<SkillTrackOption> _javascriptTracks = [
    SkillTrackOption(
      id: 'js_core',
      title: 'Modern JavaScript & Web Core (Only Learn JS)',
      subtitle: 'ES6+, Event Loop, asynchronous promises, DOM & browser engine',
      badge: 'Core Specialist',
      description: 'Master JavaScript internals: Event loop, Call Stack, Microtask queue, Closures, Prototypes, ESNext features, and Web APIs without framework dependencies.',
      icon: Icons.javascript_rounded,
      estimatedDuration: '6-8 Weeks',
      difficultyLevel: 'Beginner to Intermediate',
      targetRole: 'JavaScript Core Developer',
      careerOutcomes: ['Master Event Loop & Asynchronous execution', 'Deep dive into DOM & Browser APIs', 'Write modern TypeScript'],
      stages: const [
        TrackStage(
          stageNumber: 1,
          title: 'Event Loop & Asynchronous JS',
          description: 'Call Stack, Web APIs, Microtask vs Macrotask queue, Promises, and async/await.',
          estimatedDuration: '2 Weeks',
          nodes: [
            TrackTopicNode(title: 'Event Loop Mechanics', description: 'Call stack execution, microtasks (Promises), and macrotasks (setTimeout).', isRecommended: true),
            TrackTopicNode(title: 'Promises & async/await', description: 'Promise chaining, Promise.allSettled(), and error handling.', isRecommended: true),
          ],
        ),
        TrackStage(
          stageNumber: 2,
          title: 'Prototypes, Closures & Scope',
          description: 'Lexical scoping, closure memory retention, prototype chain, and ES6 classes.',
          estimatedDuration: '2 Weeks',
          nodes: [
            TrackTopicNode(title: 'Lexical Closures', description: 'Data encapsulation, currying, and memoization patterns.', isRecommended: true),
            TrackTopicNode(title: 'Prototypal Inheritance', description: 'Object.prototype, __proto__, and ES6 class syntax desugaring.', isRecommended: true),
          ],
        ),
      ],
    ),
    SkillTrackOption(
      id: 'js_fullstack',
      title: 'Full-Stack JavaScript & TypeScript Developer',
      subtitle: 'React / Next.js, Node.js / Express, PostgreSQL, Prisma ORM & REST/GraphQL',
      badge: 'Full Stack',
      description: 'The modern full-stack web stack: React 19, Next.js App Router, TypeScript, Node.js backend, Prisma ORM, and PostgreSQL.',
      icon: Icons.code_rounded,
      estimatedDuration: '10-14 Weeks',
      difficultyLevel: 'Intermediate to Advanced',
      targetRole: 'Full Stack JavaScript Engineer',
      careerOutcomes: ['Build scalable React & Next.js applications', 'Design backend APIs with Node.js & Express', 'Model schemas with Prisma ORM'],
      stages: const [
        TrackStage(
          stageNumber: 1,
          title: 'Frontend Mastery (React 19 & Next.js)',
          description: 'Server Components, Client Components, hooks, state, and SSR.',
          estimatedDuration: '3 Weeks',
          nodes: [
            TrackTopicNode(title: 'React Hooks & State Architecture', description: 'useState, useEffect, useMemo, and custom hooks.', isRecommended: true),
            TrackTopicNode(title: 'Next.js App Router & Server Actions', description: 'Server-side rendering, streaming, and mutation actions.', isRecommended: true),
          ],
        ),
        TrackStage(
          stageNumber: 2,
          title: 'Backend APIs (Node.js & Prisma ORM)',
          description: 'REST endpoints, middleware, authentication, and database queries.',
          estimatedDuration: '3 Weeks',
          nodes: [
            TrackTopicNode(title: 'Express / NestJS Backend', description: 'Routing, middleware, validation pipes, and error handling.', isRecommended: true),
            TrackTopicNode(title: 'Prisma ORM & PostgreSQL', description: 'Schema modeling, migrations, and relational queries.', isRecommended: true),
          ],
        ),
      ],
    ),
    SkillTrackOption(
      id: 'js_cloud',
      title: 'JavaScript Cloud & Edge Systems Engineer',
      subtitle: 'Serverless Edge functions, WebSockets, micro-frontends & high-performance runtime',
      badge: 'Cloud & Systems',
      description: 'Advanced production systems: Cloudflare Workers, Edge Computing, WebSocket real-time systems, WebAssembly (Wasm), and CI/CD pipelines.',
      icon: Icons.bolt_rounded,
      estimatedDuration: '10-12 Weeks',
      difficultyLevel: 'Advanced',
      targetRole: 'Cloud & Performance Engineer',
      careerOutcomes: ['Deploy Edge functions on Cloudflare/Vercel', 'Build real-time WebSocket servers', 'Optimize web performance & core web vitals'],
      stages: const [
        TrackStage(
          stageNumber: 1,
          title: 'Realtime WebSockets & Edge Runtime',
          description: 'Bidirectional streaming with Socket.io / WS and Cloudflare Workers.',
          estimatedDuration: '3 Weeks',
          nodes: [
            TrackTopicNode(title: 'WebSockets & Real-Time Sync', description: 'Connection lifecycle, heartbeat, and pub/sub broadcasting.', isRecommended: true),
            TrackTopicNode(title: 'Edge Computing (Cloudflare Workers)', description: 'V8 isolates, low-latency key-value storage, and edge caching.', isRecommended: true),
          ],
        ),
      ],
    ),
  ];

  // =========================================================================
  // 5. C++ TRACKS
  // =========================================================================
  static final List<SkillTrackOption> _cppTracks = [
    SkillTrackOption(
      id: 'cpp_core',
      title: 'Modern C++ & Memory Fundamentals (Only Learn C++)',
      subtitle: 'Pointers, RAII, dynamic memory, templates & Modern C++20 features',
      badge: 'Core Specialist',
      description: 'Master low-level programming: Raw and smart pointers, RAII memory management, Rule of 3/5/0, Standard Template Library (STL), and C++20 Concepts.',
      icon: Icons.memory_rounded,
      estimatedDuration: '10-12 Weeks',
      difficultyLevel: 'Beginner to Advanced',
      targetRole: 'C++ Systems Programmer',
      careerOutcomes: ['Understand pointer arithmetic & memory layouts', 'Master RAII & smart pointers', 'Utilize STL algorithms & containers'],
      stages: const [
        TrackStage(
          stageNumber: 1,
          title: 'Memory Management & Pointers',
          description: 'Stack vs heap, pointer arithmetic, references, and RAII.',
          estimatedDuration: '3 Weeks',
          nodes: [
            TrackTopicNode(title: 'Pointers & References', description: 'Address-of, dereferencing, and pointer arithmetic.', isRecommended: true),
            TrackTopicNode(title: 'Smart Pointers (unique_ptr, shared_ptr)', description: 'Automatic memory management and custom deleters.', isRecommended: true),
          ],
        ),
        TrackStage(
          stageNumber: 2,
          title: 'Object Lifecycle & Rule of 5',
          description: 'Constructors, destructors, copy/move semantics, and lvalue/rvalue references.',
          estimatedDuration: '3 Weeks',
          nodes: [
            TrackTopicNode(title: 'Move Semantics & std::move', description: 'Rvalue references (&&) and eliminating deep copies.', isRecommended: true),
            TrackTopicNode(title: 'Rule of 5 and Rule of 0', description: 'Managing resources cleanly across copy and move operations.', isRecommended: true),
          ],
        ),
      ],
    ),
    SkillTrackOption(
      id: 'cpp_game_graphics',
      title: 'Game Engine & Graphics Programmer (C++ & OpenGL)',
      subtitle: 'Math for 3D graphics, OpenGL / Vulkan rendering, physics & engine architecture',
      badge: 'Game & Graphics',
      description: 'Build game engines and 3D graphics applications: Vectors, matrices, OpenGL rendering pipeline, shaders (GLSL), scene graphs, and collision detection.',
      icon: Icons.sports_esports_rounded,
      estimatedDuration: '12-16 Weeks',
      difficultyLevel: 'Advanced',
      targetRole: 'Game Engine & Graphics Developer',
      careerOutcomes: ['Write vertex & fragment shaders', 'Build 3D rendering pipelines with OpenGL', 'Design game loop & scene graph systems'],
      stages: const [
        TrackStage(
          stageNumber: 1,
          title: '3D Math & Rendering Pipeline',
          description: 'Matrix transformations, projection, shaders, and framebuffers.',
          estimatedDuration: '4 Weeks',
          nodes: [
            TrackTopicNode(title: 'Linear Algebra for 3D Graphics', description: 'Matrices, vectors, dot/cross products, and quaternions.', isRecommended: true),
            TrackTopicNode(title: 'Modern OpenGL Pipeline (GLSL)', description: 'VAO, VBO, vertex and fragment shader programming.', isRecommended: true),
          ],
        ),
      ],
    ),
    SkillTrackOption(
      id: 'cpp_high_perf',
      title: 'High-Performance & Concurrency Engineer',
      subtitle: 'Multithreading, lock-free data structures, cache optimization & low-latency systems',
      badge: 'High Performance',
      description: 'Low-latency systems development: std::thread, atomic operations, cache lines & CPU false sharing, SIMD instructions, and financial/telecom computing.',
      icon: Icons.speed_rounded,
      estimatedDuration: '12-14 Weeks',
      difficultyLevel: 'Advanced',
      targetRole: 'Low-Latency Systems Engineer',
      careerOutcomes: ['Design lock-free queues & atomic data structures', 'Optimize CPU cache locality & avoid false sharing', 'Profile memory & CPU bottlenecks'],
      stages: const [
        TrackStage(
          stageNumber: 1,
          title: 'Multithreading & Atomic Memory Models',
          description: 'std::atomic, memory orders, mutexes, and lock-free programming.',
          estimatedDuration: '4 Weeks',
          nodes: [
            TrackTopicNode(title: 'std::atomic & Memory Orders', description: 'Sequential consistency, acquire-release, and memory barriers.', isRecommended: true),
            TrackTopicNode(title: 'CPU Cache Optimization', description: 'Cache lines, false sharing, and branch prediction.', isRecommended: true),
          ],
        ),
      ],
    ),
  ];

  // =========================================================================
  // 6. UI / UX DESIGN TRACKS
  // =========================================================================
  static final List<SkillTrackOption> _uiUxTracks = [
    SkillTrackOption(
      id: 'ui_visual_design',
      title: 'UI & Visual Design Specialist (Figma Mastery)',
      subtitle: 'Master layout, typography, color theory, design systems & micro-interactions',
      badge: 'UI Specialist',
      description: 'Craft stunning user interfaces: Auto-layout, component variants, responsive typography, WCAG contrast accessibility, and interactive Figma prototyping.',
      icon: Icons.auto_awesome_rounded,
      estimatedDuration: '6-8 Weeks',
      difficultyLevel: 'Beginner to Intermediate',
      targetRole: 'UI / Visual Designer',
      careerOutcomes: ['Design pixel-perfect interfaces in Figma', 'Build comprehensive design systems', 'Master typography & color psychology'],
      stages: const [
        TrackStage(
          stageNumber: 1,
          title: 'Design Fundamentals & Figma Basics',
          description: 'Visual hierarchy, grid layouts, auto-layout, and typography scales.',
          estimatedDuration: '2 Weeks',
          nodes: [
            TrackTopicNode(title: 'Auto-Layout & Constraints in Figma', description: 'Creating fully responsive components that adapt to screen sizes.', isRecommended: true),
            TrackTopicNode(title: 'Typography & Color Theory', description: 'Scale ratios, contrast ratios, and color palettes.', isRecommended: true),
          ],
        ),
        TrackStage(
          stageNumber: 2,
          title: 'Design Systems & Component Libraries',
          description: 'Atomic design, component variants, design tokens, and documentation.',
          estimatedDuration: '3 Weeks',
          nodes: [
            TrackTopicNode(title: 'Component Variants & Component Properties', description: 'State variants (hover, active, disabled) and props.', isRecommended: true),
            TrackTopicNode(title: 'Design Tokens & Variables', description: 'Figma variables for multi-theme (light/dark) design tokens.', isRecommended: true),
          ],
        ),
      ],
    ),
    SkillTrackOption(
      id: 'ux_research_architect',
      title: 'UX Researcher & Interaction Architect',
      subtitle: 'User research, empathy maps, journey mapping, wireframing & usability testing',
      badge: 'UX Architect',
      description: 'Solve user problems with evidence-based research: User interviews, personas, card sorting, information architecture, wireframing, and usability testing.',
      icon: Icons.travel_explore_rounded,
      estimatedDuration: '8-10 Weeks',
      difficultyLevel: 'Intermediate',
      targetRole: 'UX Researcher & Architect',
      careerOutcomes: ['Conduct generative & evaluative user research', 'Create empathy maps & user journey flows', 'Run remote & moderated usability tests'],
      stages: const [
        TrackStage(
          stageNumber: 1,
          title: 'User Research & Synthesis',
          description: 'Interview methodologies, qualitative analysis, and persona construction.',
          estimatedDuration: '3 Weeks',
          nodes: [
            TrackTopicNode(title: 'User Interviewing & Survey Design', description: 'Asking open-ended non-leading questions to uncover user pain points.', isRecommended: true),
            TrackTopicNode(title: 'Journey Mapping & Empathy Maps', description: 'Mapping touchpoints, user emotions, and opportunity areas.', isRecommended: true),
          ],
        ),
        TrackStage(
          stageNumber: 2,
          title: 'Information Architecture & Wireframing',
          description: 'Site maps, card sorting, low-fidelity wireframing, and usability heuristics.',
          estimatedDuration: '3 Weeks',
          nodes: [
            TrackTopicNode(title: 'Information Architecture & Card Sorting', description: 'Organizing content and intuitive navigation hierarchies.', isRecommended: true),
            TrackTopicNode(title: 'Usability Testing & Heuristic Evaluation', description: 'Nielsen Norman heuristics and usability test protocol.', isRecommended: true),
          ],
        ),
      ],
    ),
    SkillTrackOption(
      id: 'product_designer',
      title: 'Full-Stack Product Designer (Design to Code)',
      subtitle: 'End-to-end design strategy, product metrics, design tokens & design leadership',
      badge: 'Product Leader',
      description: 'Bridge business, user experience, and engineering: Product strategy, North Star metrics, design systems governance, handoff to engineering, and design tokens.',
      icon: Icons.lightbulb_rounded,
      estimatedDuration: '10-12 Weeks',
      difficultyLevel: 'Advanced',
      targetRole: 'Senior Product Designer',
      careerOutcomes: ['Lead end-to-end product design cycles', 'Define product UX metrics & North Star goals', 'Implement seamless design token handoffs'],
      stages: const [
        TrackStage(
          stageNumber: 1,
          title: 'Product Strategy & Business Metrics',
          description: 'Connecting UX to business KPIs, retention, activation, and conversion.',
          estimatedDuration: '3 Weeks',
          nodes: [
            TrackTopicNode(title: 'Product Discovery & Problem Framing', description: 'Double Diamond framework and hypothesis validation.', isRecommended: true),
            TrackTopicNode(title: 'UX Metrics (HEART Framework & SUS)', description: 'Happiness, Engagement, Adoption, Retention, Task success.', isRecommended: true),
          ],
        ),
      ],
    ),
  ];

  // =========================================================================
  // OTHER HIGH-QUALITY TRACKS (Frontend, Backend, Android, iOS, DevOps, etc.)
  // =========================================================================
  static final List<SkillTrackOption> _frontendTracks = [
    SkillTrackOption(
      id: 'frontend_core',
      title: 'HTML, CSS & Modern JavaScript Core',
      subtitle: 'Semantic HTML5, CSS Grid/Flexbox, responsive design & Vanilla JS',
      badge: 'Core Web',
      description: 'Master the three pillars of the web without frameworks: semantic tags, responsive styling, accessibility, and DOM manipulation.',
      icon: Icons.web_rounded,
      estimatedDuration: '6-8 Weeks',
      difficultyLevel: 'Beginner',
      targetRole: 'Core Web Developer',
      careerOutcomes: ['Write semantic HTML5', 'Build responsive CSS Grid layouts', 'Master DOM & browser APIs'],
      stages: const [
        TrackStage(
          stageNumber: 1,
          title: 'HTML5 & CSS3 Responsive Layouts',
          description: 'Semantic markup, Flexbox, CSS Grid, media queries, and typography.',
          estimatedDuration: '3 Weeks',
          nodes: [
            TrackTopicNode(title: 'CSS Grid & Flexbox Deep Dive', description: 'Grid template areas, alignment, and modern responsive layouts.', isRecommended: true),
            TrackTopicNode(title: 'Web Accessibility (WCAG & ARIA)', description: 'Keyboard navigation, screen readers, and high-contrast styling.', isRecommended: true),
          ],
        ),
      ],
    ),
    SkillTrackOption(
      id: 'frontend_react_spa',
      title: 'Modern SPA Engineer (React / Next.js & Tailwind)',
      subtitle: 'Component state, hooks, routing, Tailwind CSS & responsive applications',
      badge: 'SPA Engineer',
      description: 'The industry-standard frontend stack: React 19, TypeScript, Next.js, Tailwind CSS, TanStack Query, and state management.',
      icon: Icons.devices_rounded,
      estimatedDuration: '10-12 Weeks',
      difficultyLevel: 'Intermediate',
      targetRole: 'React Frontend Developer',
      careerOutcomes: ['Build reactive Single Page Applications', 'Implement caching with TanStack Query', 'Style modern UIs with Tailwind CSS'],
      stages: const [
        TrackStage(
          stageNumber: 1,
          title: 'React Architecture & Server State',
          description: 'Custom hooks, Context API, and asynchronous query caching.',
          estimatedDuration: '4 Weeks',
          nodes: [
            TrackTopicNode(title: 'React Hooks & Context Pattern', description: 'State colocation, reducer pattern, and custom hooks.', isRecommended: true),
            TrackTopicNode(title: 'TanStack Query (React Query)', description: 'Server state caching, optimistic updates, and background refetching.', isRecommended: true),
          ],
        ),
      ],
    ),
    SkillTrackOption(
      id: 'frontend_perf',
      title: 'Frontend Performance & Design System Architect',
      subtitle: 'Core Web Vitals, code-splitting, micro-frontends & enterprise design tokens',
      badge: 'Performance & Architecture',
      description: 'Optimizing web apps for million-user scale: LCP/FID/CLS optimization, Webpack/Vite bundler configuration, and component libraries.',
      icon: Icons.speed_rounded,
      estimatedDuration: '10-14 Weeks',
      difficultyLevel: 'Advanced',
      targetRole: 'Principal Frontend Architect',
      careerOutcomes: ['Master Core Web Vitals optimization', 'Configure high-performance bundlers', 'Architect enterprise design systems'],
      stages: const [
        TrackStage(
          stageNumber: 1,
          title: 'Core Web Vitals & Optimization',
          description: 'LCP, INP, CLS tuning, lazy loading, and code splitting.',
          estimatedDuration: '4 Weeks',
          nodes: [
            TrackTopicNode(title: 'Core Web Vitals Auditing', description: 'Lighthouse scoring, real-user monitoring, and render path optimization.', isRecommended: true),
          ],
        ),
      ],
    ),
  ];

  static final List<SkillTrackOption> _backendTracks = _pythonTracks;
  static final List<SkillTrackOption> _fullStackTracks = _javascriptTracks;
  static final List<SkillTrackOption> _androidTracks = _flutterTracks;
  static final List<SkillTrackOption> _iosTracks = _flutterTracks;
  static final List<SkillTrackOption> _dataScienceTracks = _pythonTracks;
  static final List<SkillTrackOption> _devopsTracks = _javaTracks;
  static final List<SkillTrackOption> _cyberSecurityTracks = _pythonTracks;

  // =========================================================================
  // DYNAMIC FALLBACK GENERATOR FOR ANY OTHER SKILL
  // =========================================================================
  static List<SkillTrackOption> _buildGenericTracks(String skillTitle) {
    final clean = skillTitle
        .replaceAll('Developer', '')
        .replaceAll('Engineer', '')
        .replaceAll('Specialist', '')
        .trim();

    return [
      SkillTrackOption(
        id: '${clean.toLowerCase()}_core',
        title: '$clean Language & Core Fundamentals (Only Learn $clean)',
        subtitle: 'Core syntax, built-in features, best practices & idiomatic coding',
        badge: 'Core Specialist',
        description: 'Comprehensive roadmap focused purely on $clean fundamentals, language specifications, memory model, and problem-solving patterns.',
        icon: Icons.code_rounded,
        estimatedDuration: '6-8 Weeks',
        difficultyLevel: 'Beginner to Intermediate',
        targetRole: '$clean Developer',
        careerOutcomes: [
          'Master idiomatic $clean syntax and principles',
          'Understand memory allocation and data structures',
          'Write verified, unit-tested production code',
        ],
        stages: [
          TrackStage(
            stageNumber: 1,
            title: '$clean Foundations & Core Syntax',
            description: 'Variables, data types, control flow, functions, and standard libraries.',
            estimatedDuration: '2 Weeks',
            nodes: [
              TrackTopicNode(title: 'Core Syntax & Types', description: 'Data structures, primitive types, and variable scoping.', isRecommended: true),
              TrackTopicNode(title: 'Control Flow & Logic', description: 'Conditionals, loops, error handling, and pattern matching.', isRecommended: true),
            ],
          ),
          TrackStage(
            stageNumber: 2,
            title: 'Advanced Architecture & Idiomatic Patterns',
            description: 'Object-oriented/functional abstractions, design patterns, and clean code.',
            estimatedDuration: '3 Weeks',
            nodes: [
              TrackTopicNode(title: 'Modular Design & Packages', description: 'Splitting codebases into maintainable modules and packages.', isRecommended: true),
              TrackTopicNode(title: 'Testing & Verification', description: 'Writing unit tests, integration tests, and benchmarks.', isRecommended: true),
            ],
          ),
        ],
      ),
      SkillTrackOption(
        id: '${clean.toLowerCase()}_app_dev',
        title: '$clean Professional Application Developer',
        subtitle: 'Production frameworks, databases, APIs, testing & full application lifecycle',
        badge: 'Application Engineer',
        description: 'Learn how to build real-world applications using $clean: Frameworks, relational and NoSQL databases, RESTful APIs, and state management.',
        icon: Icons.layers_rounded,
        estimatedDuration: '10-12 Weeks',
        difficultyLevel: 'Intermediate to Advanced',
        targetRole: 'Professional $clean Engineer',
        careerOutcomes: [
          'Build end-to-end applications with industry frameworks',
          'Integrate databases, migrations, and caching',
          'Deploy secure APIs with modern authentication',
        ],
        stages: [
          TrackStage(
            stageNumber: 1,
            title: 'Application Frameworks & Routing',
            description: 'Production frameworks, dependency injection, and request lifecycles.',
            estimatedDuration: '3 Weeks',
            nodes: [
              TrackTopicNode(title: 'Framework Foundations', description: 'Setting up modular application projects and routing tables.', isRecommended: true),
              TrackTopicNode(title: 'API Design & Serialization', description: 'REST / GraphQL endpoints, serializers, and validation.', isRecommended: true),
            ],
          ),
          TrackStage(
            stageNumber: 2,
            title: 'Databases, Caching & Deployment',
            description: 'Relational database modeling, query optimization, caching, and Docker.',
            estimatedDuration: '3 Weeks',
            nodes: [
              TrackTopicNode(title: 'Database Integration & ORM', description: 'Entity mapping, connection pools, and database migrations.', isRecommended: true),
              TrackTopicNode(title: 'Docker & Containerization', description: 'Packaging the application into reproducible Docker images.', isRecommended: true),
            ],
          ),
        ],
      ),
      SkillTrackOption(
        id: '${clean.toLowerCase()}_cloud_architect',
        title: '$clean Cloud & Distributed Systems Architect',
        subtitle: 'Scalable architecture, microservices, cloud deployments & performance tuning',
        badge: 'Systems Architect',
        description: 'Architecting high-scale systems with $clean: Microservices, cloud orchestration, CI/CD pipelines, observability, and distributed caching.',
        icon: Icons.cloud_circle_rounded,
        estimatedDuration: '12-14 Weeks',
        difficultyLevel: 'Advanced',
        targetRole: 'Cloud & Systems Architect',
        careerOutcomes: [
          'Design distributed microservice architectures',
          'Implement CI/CD automation and container orchestration',
          'Monitor performance, logging, and distributed tracing',
        ],
        stages: [
          TrackStage(
            stageNumber: 1,
            title: 'Distributed Systems & Microservices',
            description: 'Message brokers, event-driven design, and API gateways.',
            estimatedDuration: '3 Weeks',
            nodes: [
              TrackTopicNode(title: 'Event-Driven Architecture', description: 'Asynchronous event streaming and message queues.', isRecommended: true),
              TrackTopicNode(title: 'Observability & Metrics', description: 'Distributed tracing, structured logging, and health metrics.', isRecommended: true),
            ],
          ),
        ],
      ),
    ];
  }
}
