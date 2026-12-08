# AI Product Management: Consolidated Topic Taxonomy and Master Syllabus (state of practice, December 2026)

**How to read these notes**

- Research date: 8 December 2026. Audience: Lead BA / Product Owner, 12+ years banking and payments, non-engineer.
- The taxonomy has 18 domains (D1 to D18), about 95 topics. Each topic gives: Why, Depth (Awareness / Working knowledge / Hands-on), Subtopics, Resources.
- The domains are spread across the key-question sections below so that each sits next to the evidence it rests on. Domain index:
  - D1 ML foundations, D2 LLM and GenAI fundamentals, D3 Model landscape and selection: "Foundations" section
  - D4 Lifecycle and opportunity, D5 Data strategy, D6 Specs, prompt and context engineering, D7 RAG, D8 Agents, D9 Prototyping, D10 LLMOps: "Building" section
  - D11 Evals, D12 Observability, experimentation, metrics: "Quality" section
  - D13 Business (economics, pricing, strategy, GTM): "Business" section
  - D14 AI UX: "UX" section
  - D15 Responsible AI, safety, security, D16 Governance, regulation, IP: "Risk" section
  - D17 Banking and payments add-on: "Domain add-on" section
  - D18 Career: "Career" section
- Provenance. Facts in "Cited Findings" were retrieved in this session and carry a source link. The subtopic lists in the taxonomy are my synthesis of those syllabi plus standard practitioner knowledge; they are a curriculum design, not quoted facts.
- URL checking. Every resource URL was requested over HTTP on 8 Dec 2026. Unmarked URLs returned HTTP 200. URLs marked "(bot-blocked)" returned 403 or 429 to an automated client, which normally means the page exists but refuses scripts; open them in a browser. URLs that returned 404 were dropped.
- "[OUTDATED]" marks content that is still widely taught or still appears in older course material but no longer reflects late-2026 practice or law.

---

## Key question 1: What topics appear across leading AI PM course syllabi, and which are universal versus rare?

### Takeaway
The 2026 cohort courses (Product School, AI Product Academy / Marily Nika, Product Faculty) have converged on one spine: LLM basics, prototyping with coding agents, AI PRDs, agents and autonomy limits, evals, and AI metrics. The university-style Coursera programmes (Duke, IBM, Microsoft) still teach an older classical-ML and general-PM core. Regulation, security, unit economics, observability and any banking content are covered thinly or not at all, so they must come from primary sources.

### Cited Findings

**Product School, AI Product Management Certification (AIPC)**
- Format: 3 weeks part-time, 6 live sessions (12 live hours), 12 hands-on labs, 6 artifacts, 1 graded final project; price $2,999 as a single certification — [Product School](https://productschool.com/certifications/ai-product-management)
- Six modules, each producing an artifact: (1) save a prompt as a reusable skill file, (2) prototype the idea worth building (Lovable, Bolt or Claude Code), (3) write an AI PRD that specifies "the harness around the model", (4) decide when an agent acts on its own (autonomy, checkpoints, boundaries), (5) write the rubric that scores AI output (eval stack, human eval rubric), (6) prove the AI feature is worth keeping (metrics plan) — [Product School](https://productschool.com/certifications/ai-product-management)

**AI Product Academy (Marily Nika), AI PM Bootcamp and Certification on Maven**
- $2,500; 19 live sessions, 76 lessons, 3 projects; tools named: Claude Code, AI Studio, ChatGPT, Perplexity, NotebookLM, v0, Lovable — [Maven](https://maven.com/marily-nika/ai-pm-bootcamp)
- Live sessions cover: introduction to LLMs and the AI lifecycle; validating a product opportunity; PRDs, specs and strategy docs; three eval sessions (intro, foundations/scoping/datasets, advanced); prototyping idea-to-clickable; measuring success in AI products; productionization; conversational product case study; Claude Code deep dive; agentic AI and skill building; neural network simulation; pitch workshop; capstone demo day — [Maven](https://maven.com/marily-nika/ai-pm-bootcamp)
- Async modules include: Building AI Products 101; Traditional AI deep dive (no-code model training); strategy and cross-functional collaboration (OKRs, roadmaps, technical influence); AI algorithms and applications map; "Why AI might fail you and when NOT to use it"; GenAI and LLM deep dives; "Your AI product org in the making"; defining AI product strategy — [Maven](https://maven.com/marily-nika/ai-pm-bootcamp)

**Product Faculty, AI Product Management Certification on Maven**
- Instructor listed as Rohan Varma, Product Leader on Codex at OpenAI, formerly first PM at Cursor; $5,000 bundle including six other live certifications; next cohort 25 Jan to 27 Feb 2027; 4 to 6 hours per week — [Maven](https://maven.com/product-faculty/ai-product-management-certification)
- Visible module titles: "The AI Paradigm Shift" (4 items), "The AI Product Stack" (10 items), AI capstone project, weekly "Applied AI Lab" and "AI Build Labs". The rest of the syllabus is behind a "Show full syllabus" control — [Maven](https://maven.com/product-faculty/ai-product-management-certification)
- Search-result descriptions of the bundle name sibling certifications: Agentic Engineering ("build an autonomous agent fleet and run it unattended for 72 hours") and AI Product Strategy ("turn data, distribution, and feedback loops into defensible AI moats"). This came from search snippets of promo-code variants of the page, not from the fetched page — [Maven](https://maven.com/product-faculty/ai-product-management-certification)

**Duke University, AI Product Management Specialization (Coursera)**
- Three courses, 51 hours: Machine Learning Foundations for Product Managers (16 h), Managing Machine Learning Projects (18 h), Human Factors in AI (17 h) — [Coursera](https://www.coursera.org/specializations/ai-product-management-duke)
- Content is classical ML: ML types, algorithms, model evaluation, data science process, ML system design, MLOps, data pipelines, privacy and ethical risk, human-centred design — [Coursera](https://www.coursera.org/specializations/ai-product-management-duke)

**IBM and Microsoft (Coursera)**
- IBM AI Product Manager Professional Certificate: 10-course beginner series; starts with "Product Management: An Introduction"; includes "Product Management: Building AI-Powered Products"; covers IBM watsonx and Hugging Face (from search-result summaries of the Coursera page) — [Coursera](https://www.coursera.org/professional-certificates/ibm-ai-product-manager)
- IBM Generative AI for Product Managers Specialization exists as a separate series; first course "Generative AI: Introduction and Applications" (from search-result summary) — [Coursera](https://www.coursera.org/specializations/generative-ai-for-product-managers)
- Microsoft AI Product Manager Professional Certificate: 5-course series; first course "Enterprise Product Management Fundamentals"; topics include AI product strategy, agile methodology and Microsoft 365 (from search-result summaries) — [Coursera](https://www.coursera.org/professional-certificates/microsoft-ai-product-manager)

**Reforge**
- Reforge's AI line has included AI Foundations (foundation models through multi-agent systems, "BUILD" framework), AI Strategy, AI Productivity, Mastering AI, and AI Evals ("a practical playbook for defining, measuring, and improving the quality of AI agents"). These descriptions are from 2025 help-centre and launch material surfaced in search; the current line-up was not confirmed — [Reforge help centre](https://reforge.helpscoutdocs.com/article/224-introduction-to-reforges-ai-courses-ai-foundations-mastering-ai-and-ai-strategy)

**Evals-specialist course**
- "AI Evals for Engineers and PMs" by Hamel Husain and Shreya Shankar is listed on Maven; it is the reference course behind most eval vocabulary used in the other programmes (error analysis, LLM-as-judge) — [Maven](https://maven.com/parlance-labs/evals)

**Indian programmes**
- An InterviewBit 2026 ranking and Emeritus guides list IIT Roorkee (via Masai, 6-month Product Management with Applied AI), IIT Kanpur EICTA (4-month), IIM Kozhikode (via Simplilearn, AI product development and innovation, includes responsible AI), and ISB Online (16-week Product Management with AI and Generative AI). These are aggregator listings, not official syllabi — [InterviewBit](https://www.interviewbit.com/varsity/blog/ai-product-management-courses/)
- PM Curve's 8-week Maven course "Advanced Tech and AI for Product Managers" is shown as no longer available (per search-result summary of the page) — [Maven](https://maven.com/pmcurve-by-deepak/advanced-tech-ai-for-product-managers)
- HelloPM describes a 15-week general PM bootcamp (growth, analytics, UX, execution, technology), not an AI-specific syllabus (per search-result summary) — [HelloPM](https://hellopm.co/)

### Inferences

Coverage matrix built from the syllabi above (Y = explicit module, P = partial or implied, blank = not seen).

| Topic | Product School | AI Product Academy | Product Faculty | Duke | IBM / Microsoft | Reforge |
|---|---|---|---|---|---|---|
| Classical ML foundations | | Y | P | Y | P | |
| LLM / GenAI fundamentals | P | Y | Y | | Y | Y |
| AI lifecycle and opportunity selection | Y | Y | Y | Y | Y | P |
| Prompting, skills, context | Y | P | P | | Y | P |
| Prototyping with coding agents | Y | Y | Y | | | P |
| AI PRD / specs | Y | Y | P | | P | |
| Agents and autonomy | Y | Y | Y | | | Y |
| Evals | Y | Y | P | P (model evaluation) | | Y |
| AI metrics and success measurement | Y | Y | P | P | P | P |
| AI strategy and moats | | Y | Y | | Y | Y |
| Responsible AI and ethics | | P | | Y | P | |
| MLOps / productionization | | Y | P | Y | | |
| AI UX and human factors | | P | | Y | | |
| Unit economics and pricing | | | | | | P |
| Security, red teaming, OWASP | | | | | | |
| Regulation (EU AI Act and others) | | | | P | | |
| Observability and tracing | | | | | | P |
| Banking and payments | | | | | | |

- Universal (in nearly every current syllabus): LLM basics, AI product lifecycle, use-case selection, prototyping, AI PRD, evals, metrics, agents.
- Common but uneven: strategy and moats, responsible AI, prompt and context engineering as a distinct module, productionization.
- Rare: token economics and pricing, security, regulation by jurisdiction, observability, experimentation on non-deterministic systems, IP, sector content. For this learner these are the highest-value gaps to fill from primary sources, because they are where a banking background is an advantage.
- Product School's use of "harness" and "skill file" as syllabus vocabulary shows that the 2026 framing has moved from "prompt" to "the system around the model".
- [OUTDATED] signal: programmes whose core is supervised/unsupervised learning plus general PM (Duke, IBM, Microsoft) are still useful for foundations but do not, on their own, cover agents, evals, MCP or context engineering.

### Gaps
- Udacity AI Product Manager Nanodegree: the page loads ([Udacity](https://www.udacity.com/course/ai-product-manager-nanodegree--nd088)) but I did not retrieve its syllabus, so it is not in the matrix. Historically it was a classical-ML programme (data annotation, model building, measuring impact); that is recollection, not verified here.
- Product Faculty's full week-by-week syllabus is collapsed on the page and was not retrieved.
- Reforge's current catalogue could not be confirmed: reforge.com/courses and reforge.com/blog returned 404 to an automated client, and several search-result titles read "Reforge is joining Miro". I did not verify that acquisition or its effect on the courses.
- NextLeap, upGrad, ISB, IIM and IIT official syllabi were not retrieved; only aggregator descriptions were found. The matrix therefore excludes Indian programmes.
- IBM and Microsoft module-level content comes from search summaries, not from a full read of each course page.

---

## Key question 2: Foundations — what ML, DL and LLM fundamentals does a PM need?

### Takeaway
A PM needs enough classical ML to reason about data, labels, error types and drift, and deeper working knowledge of how LLMs behave (tokens, context, sampling, reasoning effort, tool use) because those properties drive cost, latency, quality and UX decisions. Mathematical derivations are not required.

### Cited Findings
- Duke's specialization allocates 16 hours to ML foundations for PMs (ML types, algorithms, evaluation and interpretation) — [Coursera](https://www.coursera.org/specializations/ai-product-management-duke)
- AI Product Academy teaches "Introduction to LLMs and AI Lifecycle", a traditional-AI deep dive, a neural network simulation, and optional GenAI and LLM deep dives — [Maven](https://maven.com/marily-nika/ai-pm-bootcamp)
- Reforge AI Foundations is described as covering "everything from foundation models to multi-agent systems" — [Reforge help centre](https://reforge.helpscoutdocs.com/article/224-introduction-to-reforges-ai-courses-ai-foundations-mastering-ai-and-ai-strategy)
- A Randstad Singapore AI PM posting expects candidates to trade off RAG, fine-tuning, tool calling and cost (per search-result summary) — [Randstad Singapore](https://www.randstad.com.sg/jobs/ai-product-manager_singapore_47037908/)

### Taxonomy

#### D1. Machine learning foundations (about 8 hours)

**1.1 What AI, ML, DL and GenAI are, and how they relate**
- Why: basic vocabulary for every stakeholder conversation; needed to tell predictive from generative use cases.
- Depth: Working knowledge.
- Subtopics: AI vs ML vs deep learning vs generative AI vs agents; rules-based vs learned systems; deterministic vs probabilistic software; narrow vs general capability; discriminative vs generative models; the "AI is a feature, a product, or a platform" distinction.
- Resources: [AI for Everyone (DeepLearning.AI)](https://www.deeplearning.ai/courses/ai-for-everyone/); [Elements of AI](https://www.elementsofai.com/); [Lenny's AI glossary](https://www.lennysnewsletter.com/p/an-ai-glossary)

**1.2 Learning paradigms**
- Why: determines what data and labels a use case needs.
- Depth: Working knowledge.
- Subtopics: supervised learning (classification, regression); unsupervised (clustering, anomaly detection, dimensionality reduction); semi-supervised and self-supervised learning; reinforcement learning (agent, environment, reward, policy; RLHF); transfer learning; recommender systems; time-series forecasting; where each shows up in banking (fraud scoring, credit scoring, segmentation, next-best-action).
- Resources: [Google ML Crash Course](https://developers.google.com/machine-learning/crash-course); [Duke ML Foundations for PMs](https://www.coursera.org/specializations/ai-product-management-duke)

**1.3 The model development process**
- Why: a PM owns the problem framing, the data and the acceptance bar.
- Depth: Working knowledge.
- Subtopics: problem framing; features and labels; train / validation / test split; overfitting and underfitting; bias-variance; baselines and heuristics-first ("Rule 1: don't be afraid to launch without ML"); hyperparameters; data leakage; cross-validation; CRISP-DM.
- Resources: [Google Rules of ML](https://developers.google.com/machine-learning/guides/rules-of-ml); [Google ML Crash Course](https://developers.google.com/machine-learning/crash-course)

**1.4 Classical model evaluation metrics**
- Why: fraud, AML and credit conversations are conducted in these terms; interviewers ask precision vs recall trade-offs.
- Depth: Working knowledge (must compute by hand on a confusion matrix).
- Subtopics: confusion matrix; accuracy and why it misleads on imbalanced data; precision, recall, F1; false positive rate; ROC-AUC and PR-AUC; threshold setting and cost of errors; calibration; regression metrics (MAE, RMSE); ranking metrics (NDCG, MRR, precision@k); KS and Gini in credit; lift and capture rate in fraud.
- Resources: [Google ML Crash Course: classification](https://developers.google.com/machine-learning/crash-course)

**1.5 Neural networks and deep learning intuition**
- Why: enough to explain why LLMs need GPUs, data and training time.
- Depth: Awareness.
- Subtopics: neurons, layers, weights, parameters; loss and gradient descent; backpropagation (concept only); CNNs, RNNs and their replacement by transformers; GPUs and compute; parameters vs hyperparameters.
- Resources: [3Blue1Brown neural networks](https://www.3blue1brown.com/topics/neural-networks); [Transformer Explainer (interactive)](https://poloclub.github.io/transformer-explainer/)

**1.6 Training vs inference**
- Why: cost structure, latency and data-privacy questions differ between the two.
- Depth: Working knowledge.
- Subtopics: pre-training, fine-tuning, inference; training cost vs serving cost; batch vs real-time inference; online vs offline learning; knowledge cutoff; model versions and deprecation; drift (data drift, concept drift) and retraining.
- Resources: [Generative AI for Everyone](https://www.deeplearning.ai/courses/generative-ai-for-everyone/); [ml-ops.org](https://ml-ops.org/)

#### D2. LLM and generative AI fundamentals (about 14 hours)

**2.1 Transformers and how LLMs generate text**
- Why: explains hallucination, non-determinism and context limits from first principles.
- Depth: Working knowledge (explain in plain language; no maths).
- Subtopics: next-token prediction; attention and self-attention (intuition); encoder vs decoder; pre-training on large corpora; instruction tuning and RLHF; system / user / assistant roles; why models are stateless between calls.
- Resources: [The Illustrated Transformer](https://jalammar.github.io/illustrated-transformer/); [Karpathy, Intro to LLMs](https://www.youtube.com/watch?v=zjkBMFhNj_g) (bot-blocked); [Karpathy, Deep dive into LLMs](https://www.youtube.com/watch?v=7xTGNNLPyMI) (bot-blocked); paper: [Attention Is All You Need](https://arxiv.org/abs/1706.03762)

**2.2 Tokens and tokenization**
- Why: tokens are the unit of cost, context and rate limits.
- Depth: Hands-on (count tokens for a real prompt).
- Subtopics: tokens vs words vs characters; language differences (Arabic, Hindi, Mandarin tokenise differently from English); input vs output tokens; cached tokens; reasoning tokens; max output tokens; rate limits (requests and tokens per minute).
- Resources: [OpenAI tokenizer](https://platform.openai.com/tokenizer); [Claude pricing and token docs](https://docs.claude.com/en/docs/about-claude/pricing)

**2.3 Context window**
- Why: defines what the model can "see"; drives RAG, memory and compaction design.
- Depth: Working knowledge.
- Subtopics: context window size; input vs output budget; context rot and attention degradation in long contexts; "lost in the middle"; context as a finite resource; long-context vs retrieval trade-off; compaction and summarisation.
- Resources: [Anthropic, Effective context engineering for AI agents](https://www.anthropic.com/engineering/effective-context-engineering-for-ai-agents)

**2.4 Sampling and generation parameters**
- Why: these settings explain variance and are a standard interview question.
- Depth: Working knowledge.
- Subtopics: temperature; top-p and top-k; seed and reproducibility limits; stop sequences; max tokens; structured outputs and JSON schema; logprobs; why temperature 0 is still not fully deterministic. Note: several current reasoning models restrict or ignore sampling parameters, so "tune the temperature" advice is [OUTDATED] as a universal lever; check the model's documentation.
- Resources: [OpenAI prompt engineering guide](https://platform.openai.com/docs/guides/prompt-engineering); [Prompting Guide](https://www.promptingguide.ai/)

**2.5 Embeddings and vector representations**
- Why: basis of semantic search, RAG, clustering, deduplication and recommendation.
- Depth: Working knowledge.
- Subtopics: embedding as a meaning vector; cosine similarity; embedding models vs generative models; dimensionality; vector databases; multilingual embeddings; use in classification and anomaly detection.
- Resources: [Pinecone learning centre: RAG](https://www.pinecone.io/learn/retrieval-augmented-generation/); [Hugging Face LLM course](https://huggingface.co/learn/llm-course)

**2.6 Hallucination and other failure modes**
- Why: the central product risk; must be designed around, not wished away.
- Depth: Working knowledge.
- Subtopics: hallucination / confabulation; fabricated citations; sycophancy; instruction drift; refusal and over-refusal; prompt sensitivity; knowledge cutoff errors; arithmetic and counting weakness; inconsistency across runs; grounding as mitigation.
- Resources: [What we learned from a year of building with LLMs](https://www.oreilly.com/radar/what-we-learned-from-a-year-of-building-with-llms-part-i/); [NIST AI 600-1 Generative AI Profile](https://nvlpubs.nist.gov/nistpubs/ai/NIST.AI.600-1.pdf)

**2.7 Reasoning models and extended thinking**
- Why: reasoning effort is now a product dial that trades quality against latency and cost.
- Depth: Working knowledge.
- Subtopics: chain-of-thought vs built-in reasoning; thinking / reasoning tokens and their billing; effort levels; when reasoning helps (multi-step, planning, analysis) and when it wastes money (lookup, classification); interleaved thinking with tool use; latency impact on UX.
- Resources: [Claude extended thinking docs](https://docs.claude.com/en/docs/build-with-claude/extended-thinking); [OpenAI reasoning guide](https://platform.openai.com/docs/guides/reasoning)

**2.8 Multimodal models**
- Why: documents, voice and images are core banking inputs (KYC documents, cheques, call recordings).
- Depth: Awareness to working knowledge.
- Subtopics: vision input (documents, charts, screenshots); OCR vs vision-language models; speech-to-text, text-to-speech, real-time voice; image and video generation (diffusion); computer use / browser use; multimodal embeddings; deepfake risk.
- Resources: [Generative AI for Everyone](https://www.deeplearning.ai/courses/generative-ai-for-everyone/); [FT visual explainer on generative AI](https://ig.ft.com/generative-ai/)

**2.9 Ways to adapt a model: prompting, context, RAG, fine-tuning, distillation**
- Why: the single most common technical interview question ("RAG or fine-tune?").
- Depth: Working knowledge.
- Subtopics: decision ladder (prompt first, then context and examples, then retrieval, then tools, then fine-tuning); what each changes (behaviour vs knowledge); fine-tuning types (full, LoRA / PEFT, instruction, reinforcement fine-tuning); distillation; data needs and maintenance cost; when fine-tuning is right (style, format, latency, cost at scale, narrow classification). [OUTDATED]: treating fine-tuning as the default route to domain knowledge.
- Resources: [Chip Huyen, Building LLM applications for production](https://huyenchip.com/2023/04/11/llm-engineering.html); [Chip Huyen, AI Engineering book resources](https://github.com/chiphuyen/aie-book) (bot-blocked); [a16z, Emerging architectures for LLM applications](https://a16z.com/emerging-architectures-for-llm-applications/)

#### D3. Model landscape, selection and build-vs-buy (about 6 hours)

**3.1 Model landscape**
- Why: a PM chooses or approves the model and must justify it.
- Depth: Working knowledge.
- Subtopics: frontier vs mid-tier vs small models; small language models (SLMs) and on-device inference; open-weight vs closed / API models; open source vs open weights vs open licence; model families and tiers from the major labs; specialised models (embedding, reranking, speech, vision, code); sovereign and regional models (relevant in the UAE, India and Singapore); model hubs.
- Resources: [Artificial Analysis](https://artificialanalysis.ai/); [Stanford AI Index](https://hai.stanford.edu/ai-index); [State of AI Report](https://www.stateof.ai/)

**3.2 Benchmarks and leaderboards**
- Why: needed to read vendor claims critically.
- Depth: Awareness.
- Subtopics: public benchmarks vs your own evals; benchmark saturation and contamination; arena-style human preference rankings; agentic and coding benchmarks; task-horizon measurement; why leaderboard rank does not predict performance on your task.
- Resources: [LMArena](https://lmarena.ai/) (bot-blocked); [SWE-bench](https://www.swebench.com/); [METR, measuring AI ability to complete long tasks](https://metr.org/blog/2025-03-19-measuring-ai-ability-to-complete-long-tasks/)

**3.3 Model selection criteria**
- Why: produces the model decision record in a PRD.
- Depth: Hands-on (build a comparison on your own eval set).
- Subtopics: quality on your evals; latency (time to first token, tokens per second); price per million tokens; context window; modality; tool-use reliability; data residency and hosting region; privacy terms and zero-retention options; rate limits; deprecation policy; model routing and cascades (cheap model first, escalate); fallbacks across providers.
- Resources: [Artificial Analysis](https://artificialanalysis.ai/); [OpenAI API pricing](https://openai.com/api/pricing/); [Claude pricing](https://docs.claude.com/en/docs/about-claude/pricing)

**3.4 Build vs buy vs partner**
- Why: a standard strategy and interview question; in banks it is also an outsourcing and third-party-risk decision.
- Depth: Working knowledge.
- Subtopics: API model vs hosted open-weight vs self-hosted vs trained in-house; cloud platforms (Bedrock, Vertex AI, Azure / Microsoft Foundry); buying an AI application vs building on a platform; total cost of ownership; vendor lock-in and portability; third-party and concentration risk; procurement due diligence questions for AI vendors.
- Resources: [a16z, Who owns the generative AI platform?](https://a16z.com/who-owns-the-generative-ai-platform/); [Ollama (try open-weight models locally)](https://ollama.com/)

### Inferences
- Depth should be asymmetric: D1 at awareness to working level (about 8 hours), D2 at working level (about 14 hours). Only token counting and model comparison need hands-on practice.
- For this learner, classical metrics (1.4) deserve more time than most GenAI courses give, because fraud, AML and credit conversations in banks still run on precision, recall, false-positive rates and thresholds.
- Specific model names, context sizes and prices change every few months. The syllabus should teach the comparison method and send the learner to live sources (provider pricing pages, Artificial Analysis) for current values.

### Gaps
- I did not verify current frontier model names, context sizes or prices in this session, so none are stated.
- The statement in 2.4 that some reasoning models restrict sampling parameters is from background knowledge, not checked against each provider's documentation here.

---

## Key question 3: Building — lifecycle, opportunity selection, data, specs, prompts and context, RAG, agents, prototyping, model choice, LLMOps

### Takeaway
By late 2026 the "building" curriculum is organised around the system surrounding the model: context, tools, memory, autonomy limits and the eval loop. Agents, MCP, context engineering and prototyping with coding agents are first-class topics in current syllabi, and the PM is expected to produce working prototypes and AI-specific specs, not only documents.

### Cited Findings
- Product School's module 3 teaches "the harness around the model as the product" and an AI PRD "specifying every harness surface"; module 4 produces an "agent control panel covering autonomy, checkpoints, and boundaries" — [Product School](https://productschool.com/certifications/ai-product-management)
- Product School's module 1 treats prompts as product configuration and has learners save a prompt pattern as a portable skill file — [Product School](https://productschool.com/certifications/ai-product-management)
- AI Product Academy includes sessions on Claude Code, agentic AI and skill building, prototyping with AI Studio, v0 and Lovable, and productionization — [Maven](https://maven.com/marily-nika/ai-pm-bootcamp)
- A Singapore AI PM posting expects prototyping with tools like Claude Code or Codex (per search-result summary) — [Randstad Singapore](https://www.randstad.com.sg/jobs/ai-product-manager_singapore_47037908/)
- Interview-prep sources report that agent system design rounds test tools, memory, orchestration, evals, fallbacks and human oversight (prep-site reporting, not company disclosure) — [Exponent](https://www.tryexponent.com/blog/ai-product-manager-interview-questions)

### Taxonomy

#### D4. AI product lifecycle, opportunity identification and discovery (about 10 hours)

**4.1 The AI product development lifecycle**
- Why: AI products are empirical; the lifecycle is a loop of build, measure, analyse errors, improve.
- Depth: Working knowledge.
- Subtopics: classical ML lifecycle (problem, data, model, evaluate, deploy, monitor); LLM application lifecycle (prototype, evals, pilot, guarded rollout, continuous improvement); eval-driven development; differences from deterministic software delivery; the continuous calibration idea (start with low autonomy and high human control, widen as evidence accumulates); model upgrades as a recurring lifecycle event.
- Resources: [What we learned from a year of building with LLMs](https://www.oreilly.com/radar/what-we-learned-from-a-year-of-building-with-llms-part-i/); [Applied LLMs](https://applied-llms.org/); [Lenny's Newsletter, counterintuitive advice for building AI products](https://www.lennysnewsletter.com/p/counterintuitive-advice-for-building-ai-products)

**4.2 AI opportunity identification and use-case selection**
- Why: most AI failures are wrong-problem failures.
- Depth: Hands-on (score a backlog of real use cases).
- Subtopics: jobs-to-be-done for AI; task decomposition of a workflow; automation vs augmentation; value / feasibility / risk scoring; data availability check; error tolerance and cost of a wrong answer; frequency and volume; "when NOT to use AI"; rules or search as a cheaper alternative; feature vs product vs platform; internal productivity vs customer-facing; use-case portfolio and sequencing.
- Resources: [Google PAIR People + AI Guidebook](https://pair.withgoogle.com/guidebook/); [SVPG on AI product management](https://www.svpg.com/ai-product-management/)

**4.3 Discovery and user research for AI products**
- Why: users cannot specify what they want from a probabilistic system until they see it.
- Depth: Working knowledge.
- Subtopics: prototype-led discovery; Wizard-of-Oz and concierge tests; observing real workflows and expert judgement; collecting real inputs to seed an eval set; mental-model research; trust and willingness-to-delegate research; using AI for synthesis of interviews (and its limits).
- Resources: [Google PAIR People + AI Guidebook](https://pair.withgoogle.com/guidebook/); [Lenny's Newsletter, a guide to AI prototyping for PMs](https://www.lennysnewsletter.com/p/a-guide-to-ai-prototyping-for-product)

**4.4 Feasibility and risk assessment**
- Why: links the use case to the control and regulatory tier before build starts.
- Depth: Working knowledge.
- Subtopics: technical feasibility spike; data readiness; risk tiering (materiality, customer impact, autonomy level); regulatory classification (for example EU AI Act high-risk categories such as creditworthiness assessment); human-oversight requirement; go / no-go criteria.
- Resources: [NIST AI Risk Management Framework](https://www.nist.gov/itl/ai-risk-management-framework); [MAS Project MindForge](https://www.mas.gov.sg/schemes-and-initiatives/project-mindforge)

**4.5 Working with AI teams**
- Why: AI PMs coordinate more specialist roles than a normal squad.
- Depth: Working knowledge.
- Subtopics: roles (AI engineer, ML engineer, data scientist, data engineer, applied scientist, evaluation lead, domain expert, model risk, legal, security); who owns evals and the golden dataset; the domain expert as "benevolent dictator" of quality judgements; research vs product timelines; AI product org models (central platform team, embedded, hub-and-spoke); estimating under uncertainty.
- Resources: [Hamel Husain, field guide to rapidly improving AI products](https://hamel.dev/blog/posts/field-guide/); [Duke, Managing ML Projects](https://www.coursera.org/specializations/ai-product-management-duke)

#### D5. Data strategy (about 6 hours)

**5.1 Data as a product input**
- Why: data quality caps model and retrieval quality.
- Depth: Working knowledge.
- Subtopics: structured vs unstructured data; data inventory and lineage; data quality dimensions; labelling and annotation (guidelines, inter-annotator agreement, vendors); ground truth; class imbalance; data freshness; knowledge-base hygiene for RAG (duplicates, stale policy documents, versioning).
- Resources: [Google ML Crash Course](https://developers.google.com/machine-learning/crash-course); [Hidden technical debt in ML systems (paper)](https://papers.nips.cc/paper/2015/hash/86df7dcfd896fcaf2674f757a2463eba-Abstract.html)

**5.2 Data flywheels and feedback loops**
- Why: the main source of a durable advantage and of continuous quality improvement.
- Depth: Working knowledge.
- Subtopics: explicit feedback (thumbs, ratings, corrections) vs implicit (edits, retries, abandonment, copy, escalation); turning production traces into eval cases; proprietary data and workflow data as a moat; cold-start problem; feedback instrumentation as a launch requirement; consent and purpose limits on reuse.
- Resources: [a16z, Emerging architectures for LLM applications](https://a16z.com/emerging-architectures-for-llm-applications/); [Applied LLMs](https://applied-llms.org/)

**5.3 Synthetic data**
- Why: used to bootstrap evals and to cover rare or sensitive cases.
- Depth: Awareness to working knowledge.
- Subtopics: generating test inputs along dimensions (persona, intent, scenario); synthetic vs real data trade-offs; privacy-preserving synthetic data; risk of model-generated test sets being unrepresentative.
- Resources: [Hamel Husain, evals FAQ](https://hamel.dev/blog/posts/evals-faq/)

**5.4 Data governance and privacy by design**
- Why: in a bank this decides whether a use case can ship at all.
- Depth: Working knowledge.
- Subtopics: PII and sensitive data classification; data minimisation; masking, redaction and tokenisation before model calls; residency and cross-border transfer; retention; training-on-customer-data terms with vendors; role-based access carried through into retrieval (document-level permissions); data-subject rights; confidential computing and private deployment options.
- Resources: [NIST AI 600-1](https://nvlpubs.nist.gov/nistpubs/ai/NIST.AI.600-1.pdf); [PDPC Model AI Governance Framework](https://www.pdpc.gov.sg/help-and-resources/2020/01/model-ai-governance-framework)

#### D6. AI specs, prompt engineering and context engineering (about 14 hours)

**6.1 The AI PRD / AI spec**
- Why: the PM's core artifact; an AI spec must define behaviour, quality bar and failure handling, not only features.
- Depth: Hands-on (write one).
- Subtopics: problem and user; in-scope and out-of-scope behaviours; example inputs with ideal outputs; quality criteria and eval plan; model and architecture decision record; context sources and tools; autonomy level and human checkpoints; guardrails and refusal policy; latency and cost budgets; fallback and failure states; data and privacy; launch gates; monitoring plan; behaviour specifications ("model spec" style documents); system prompt as a versioned product artifact.
- Resources: [Aakash Gupta, AI PRD](https://www.news.aakashg.com/p/ai-prd); [OpenAI Model Spec (example of a behaviour specification)](https://model-spec.openai.com/); [Product School AIPC syllabus (AI PRD module)](https://productschool.com/certifications/ai-product-management)

**6.2 Prompt engineering**
- Why: still the fastest lever on behaviour; PMs are expected to write and iterate prompts themselves.
- Depth: Hands-on.
- Subtopics: clear and direct instructions; role and audience; giving context and the reason behind a rule; few-shot examples; structuring with delimiters or XML tags; output format control and structured outputs; step-by-step reasoning prompts; prompt chaining; system vs user prompt; prompt versioning and regression testing; meta-prompting (using a model to draft prompts); prompt templates and variables. [OUTDATED]: "magic phrase" tricks, shouting in capitals, tipping or threatening the model, and long persona preambles as the main technique.
- Resources: [Claude prompt engineering overview](https://docs.claude.com/en/docs/build-with-claude/prompt-engineering/overview); [OpenAI prompt engineering guide](https://platform.openai.com/docs/guides/prompt-engineering); [Anthropic interactive prompt tutorial](https://github.com/anthropics/prompt-eng-interactive-tutorial) (bot-blocked)

**6.3 Context engineering**
- Why: for agents and long tasks, what is in the context window matters more than prompt wording.
- Depth: Working knowledge.
- Subtopics: context as a finite attention budget; system prompt "right altitude" (neither brittle rules nor vague guidance); tool definitions as context; just-in-time retrieval vs pre-loading; compaction; structured note-taking and external memory; sub-agent context isolation; progressive disclosure; context rot; token-efficient tool results.
- Resources: [Anthropic, Effective context engineering for AI agents](https://www.anthropic.com/engineering/effective-context-engineering-for-ai-agents); [Anthropic engineering blog index](https://www.anthropic.com/engineering)

**6.4 Skills, instructions files and reusable prompt assets**
- Why: 2026 courses teach packaging procedures as reusable skill files; it is how teams standardise agent behaviour.
- Depth: Hands-on.
- Subtopics: skill files (instructions plus optional scripts and resources, loaded on demand); project instruction files; prompt libraries; versioning and ownership; skills vs tools vs MCP servers; governance of shared prompt assets.
- Resources: [Anthropic, Equipping agents for the real world with Agent Skills](https://www.anthropic.com/engineering/equipping-agents-for-the-real-world-with-agent-skills); [Anthropic courses (Skilljar)](https://anthropic.skilljar.com/)

#### D7. Retrieval-augmented generation and knowledge systems (about 10 hours)

**7.1 RAG architecture**
- Why: the default pattern for grounding answers in enterprise knowledge; asked in almost every interview.
- Depth: Working knowledge (draw the pipeline and name failure points).
- Subtopics: ingestion, parsing, chunking, embedding, indexing; query understanding and rewriting; retrieval (dense / vector, sparse / BM25, hybrid); reranking; context assembly; generation with citations; metadata filtering; access control at retrieval time.
- Resources: [RAG paper (Lewis et al.)](https://arxiv.org/abs/2005.11401); [Pinecone learning centre: RAG](https://www.pinecone.io/learn/retrieval-augmented-generation/); [Anthropic, Contextual Retrieval](https://www.anthropic.com/news/contextual-retrieval)

**7.2 Advanced and agentic retrieval**
- Why: naive "embed and fetch top-k" underperforms on real corpora.
- Depth: Awareness to working knowledge.
- Subtopics: contextual retrieval; query decomposition and multi-hop; agentic search (the model decides what to search and when); GraphRAG and knowledge graphs; text-to-SQL and structured data retrieval; multimodal RAG over PDFs and tables; long-context stuffing vs retrieval; caching. [OUTDATED]: treating a vector database alone as the RAG solution.
- Resources: [Anthropic, Contextual Retrieval](https://www.anthropic.com/news/contextual-retrieval); [Eugene Yan, Patterns for building LLM-based systems](https://eugeneyan.com/writing/llm-patterns/)

**7.3 RAG quality and evaluation**
- Why: separates retrieval failures from generation failures.
- Depth: Working knowledge.
- Subtopics: retrieval metrics (recall@k, precision@k, MRR, NDCG); generation metrics (faithfulness / groundedness, answer relevance, citation accuracy, completeness); "no answer" handling; stale or conflicting documents; chunking errors; evaluating each stage separately.
- Resources: [Hamel Husain, evals FAQ](https://hamel.dev/blog/posts/evals-faq/); [Eugene Yan, Patterns for building LLM-based systems](https://eugeneyan.com/writing/llm-patterns/)

**7.4 Knowledge management as a product responsibility**
- Why: content ownership, freshness and permissions are product and operating-model problems.
- Depth: Working knowledge.
- Subtopics: source-of-truth designation; content lifecycle and expiry; document-level entitlements; multilingual content; audit trail of which sources informed an answer; feedback loop to content owners.
- Resources: [What we learned from a year of building with LLMs](https://www.oreilly.com/radar/what-we-learned-from-a-year-of-building-with-llms-part-i/)

#### D8. Agents and agentic systems (about 20 hours)

**8.1 What an agent is; workflows vs agents**
- Why: the vocabulary for the dominant 2026 product pattern.
- Depth: Working knowledge.
- Subtopics: definitions (model using tools in a loop toward a goal); workflows (predefined code paths) vs agents (model-directed); the augmented LLM (retrieval, tools, memory); when not to build an agent; simplest-solution-first principle; autonomy spectrum (copilot, supervised agent, autonomous agent).
- Resources: [Anthropic, Building effective agents](https://www.anthropic.com/engineering/building-effective-agents); [OpenAI, A practical guide to building agents (PDF)](https://cdn.openai.com/business-guides-and-resources/a-practical-guide-to-building-agents.pdf); [Lilian Weng, LLM-powered autonomous agents](https://lilianweng.github.io/posts/2023-06-23-agent/)

**8.2 Agentic workflow patterns**
- Why: lets a PM read and challenge an architecture diagram.
- Depth: Working knowledge.
- Subtopics: prompt chaining; routing; parallelisation (sectioning, voting); orchestrator-workers; evaluator-optimiser; ReAct loop; plan-and-execute; reflection; handoffs; human-in-the-loop checkpoints.
- Resources: [Anthropic, Building effective agents](https://www.anthropic.com/engineering/building-effective-agents); [Hugging Face Agents Course](https://huggingface.co/learn/agents-course)

**8.3 Tool use and function calling**
- Why: tools define what an agent can actually do and therefore its risk.
- Depth: Working knowledge.
- Subtopics: function calling mechanics; tool schema and descriptions; tool design for agents (clear names, few overlapping tools, token-efficient outputs, helpful errors); read vs write tools; idempotency and reversibility of actions; code execution and sandboxes; computer use and browser agents; tool-call accuracy as a metric.
- Resources: [Anthropic, Writing effective tools for agents](https://www.anthropic.com/engineering/writing-tools-for-agents); [OpenAI Cookbook](https://cookbook.openai.com/)

**8.4 Model Context Protocol (MCP)**
- Why: the common standard for connecting models to tools and data; named in interviews and job descriptions.
- Depth: Working knowledge (explain host, client, server; evaluate an MCP integration).
- Subtopics: purpose (one protocol instead of bespoke integrations); hosts, clients and servers; primitives (tools, resources, prompts); local vs remote servers; authentication and authorisation; registries and connector directories; MCP security risks (tool poisoning, over-broad scopes, untrusted servers); MCP vs plain APIs vs skills.
- Resources: [Model Context Protocol site](https://modelcontextprotocol.io/); [Anthropic, Introducing the Model Context Protocol](https://www.anthropic.com/news/model-context-protocol)

**8.5 Agent-to-agent protocols and interoperability**
- Why: multi-vendor agent ecosystems and agentic commerce depend on them.
- Depth: Awareness.
- Subtopics: Agent2Agent (A2A) protocol (agent cards, tasks, discovery); how A2A relates to MCP (agent-to-agent vs agent-to-tool); agent identity; agent registries; commerce protocols built on top (see D17).
- Resources: [A2A protocol site](https://a2a-protocol.org/); [Kaggle agents whitepaper](https://www.kaggle.com/whitepaper-agents)

**8.6 Memory and state**
- Why: governs personalisation, long tasks and privacy exposure.
- Depth: Working knowledge.
- Subtopics: short-term (context window) vs long-term memory; episodic, semantic, procedural memory; file-based and note-taking memory; memory retrieval; memory poisoning; user controls (view, edit, delete); retention and privacy implications; session resumption.
- Resources: [Anthropic, Effective context engineering for AI agents](https://www.anthropic.com/engineering/effective-context-engineering-for-ai-agents); [Lilian Weng, LLM-powered autonomous agents](https://lilianweng.github.io/posts/2023-06-23-agent/)

**8.7 Multi-agent systems and orchestration**
- Why: common in enterprise proposals; PMs must know when the extra cost is justified.
- Depth: Awareness to working knowledge.
- Subtopics: orchestrator and sub-agents; parallel research agents; context isolation benefits; token cost multiplication; coordination failures and cascading errors; single agent with good tools vs multi-agent; orchestration frameworks and agent SDKs as a category (names change quickly; learn the category).
- Resources: [Anthropic, How we built our multi-agent research system](https://www.anthropic.com/engineering/multi-agent-research-system); [12-factor agents](https://github.com/humanlayer/12-factor-agents) (bot-blocked)

**8.8 Agent harness, long-running and background agents**
- Why: the harness (loop, permissions, context management, verification) is what courses now call "the product".
- Depth: Working knowledge.
- Subtopics: agent loop; permission modes and approval prompts; sandboxing; checkpoints and rollback; compaction for long runs; scheduled and background agents; verification steps (tests, self-checks); stop conditions and budgets (steps, tokens, time, spend).
- Resources: [Claude Code overview](https://code.claude.com/docs/en/overview); [Anthropic, Claude Code best practices](https://www.anthropic.com/engineering/claude-code-best-practices)

**8.9 Agent product design decisions**
- Why: the PM owns autonomy limits and accountability.
- Depth: Hands-on (write an autonomy and control specification).
- Subtopics: autonomy levels by action type; which actions need approval; spend and scope limits; identity and delegated authority (acting on behalf of a user); audit logs; kill switch; escalation to humans; agent failure modes (goal drift, loops, tool misuse, premature completion claims); liability for agent actions.
- Resources: [IMDA Model AI Governance Framework for Agentic AI (PDF)](https://www.imda.gov.sg/-/media/imda/files/about/emerging-tech-and-research/artificial-intelligence/mgf-for-agentic-ai.pdf); [OpenAI, A practical guide to building agents (PDF)](https://cdn.openai.com/business-guides-and-resources/a-practical-guide-to-building-agents.pdf)

#### D9. Prototyping and the AI-native PM workflow (about 16 hours, mostly practice)

**9.1 AI prototyping ("vibe coding") tools**
- Why: taught in every 2026 cohort course and requested in job descriptions; a PM is expected to show a working prototype.
- Depth: Hands-on.
- Subtopics: tool categories — chat assistants with artifacts / canvas; prompt-to-app builders (Lovable, Bolt, v0, Replit); AI IDEs and coding agents (Cursor, Claude Code, Codex, GitHub Copilot); model playgrounds (Google AI Studio, provider consoles); choosing a tool by goal (clickable UI vs working backend vs real codebase); from prototype to pull request; limits (security, maintainability, hidden defects).
- Resources: [Lenny's Newsletter, a guide to AI prototyping for PMs](https://www.lennysnewsletter.com/p/a-guide-to-ai-prototyping-for-product); [Claude Code overview](https://code.claude.com/docs/en/overview); tools: [Lovable](https://lovable.dev/) (bot-blocked), [v0](https://v0.app/), [Bolt](https://bolt.new/), [Replit](https://replit.com/), [Cursor](https://www.cursor.com/)

**9.2 Spec-driven and agentic development practices**
- Why: explains how engineering teams now work, so estimates and roles make sense.
- Depth: Awareness to working knowledge.
- Subtopics: spec-first and plan-first workflows; tests as the verification signal for agents; code review of AI-written code; parallel agents and worktrees; project instruction files; what stays human (architecture, security review, product judgement); prototype vs production gap.
- Resources: [Anthropic, Claude Code best practices](https://www.anthropic.com/engineering/claude-code-best-practices)

**9.3 Using AI for PM work**
- Why: "AI-native PM" is now an expectation in itself.
- Depth: Hands-on.
- Subtopics: research and synthesis (deep research tools, NotebookLM-style grounded notebooks); drafting PRDs and strategy docs; data analysis with code-running assistants; meeting and feedback synthesis; building personal agents and automations; connectors and MCP servers to work tools; verifying AI output and citing sources; confidentiality rules for work data.
- Resources: [Anthropic learning resources](https://www.anthropic.com/learn); [OpenAI Academy](https://academy.openai.com/); [Google AI Essentials](https://grow.google/ai-essentials/)

**9.4 No-code and low-code agent and workflow builders**
- Why: fastest path for a non-engineer to build an end-to-end agent for a portfolio.
- Depth: Hands-on.
- Subtopics: visual workflow automation tools; provider agent builders; triggers, steps, tools, human approval nodes; testing and logging in these tools; when to graduate to code.
- Resources: [Kaggle 5-day AI Agents course](https://www.kaggle.com/learn-guide/5-day-agents); [Kaggle 5-day Gen AI course](https://www.kaggle.com/learn-guide/5-day-genai)

#### D10. LLMOps, MLOps and production readiness (about 8 hours)

**10.1 MLOps and LLMOps concepts**
- Why: awareness needed to plan releases and ask the right questions.
- Depth: Awareness.
- Subtopics: MLOps (data and model versioning, training pipelines, model registry, feature store, CI/CD for models, monitoring, retraining); LLMOps differences (prompt and config versioning, eval gates in CI, trace logging, model-provider dependency); "AI engineering" as the discipline between ML and software engineering.
- Resources: [ml-ops.org](https://ml-ops.org/); [Chip Huyen, AI Engineering book resources](https://github.com/chiphuyen/aie-book) (bot-blocked); [Hidden technical debt in ML systems](https://papers.nips.cc/paper/2015/hash/86df7dcfd896fcaf2674f757a2463eba-Abstract.html)

**10.2 Deployment and release management**
- Why: AI releases need staged exposure and rollback.
- Depth: Working knowledge.
- Subtopics: shadow mode; canary and percentage rollout; feature flags; champion / challenger; prompt and model version pinning; rollback; eval gates before release; release notes for behaviour changes; internal dogfooding and pilot design.
- Resources: [Google SRE book](https://sre.google/sre-book/table-of-contents/); [Applied LLMs](https://applied-llms.org/)

**10.3 Performance, reliability and scaling**
- Why: latency and availability are user-facing product properties.
- Depth: Working knowledge.
- Subtopics: time to first token; streaming; throughput; rate limits and quotas; provisioned vs on-demand capacity; prompt caching; batch processing; semantic caching; retries, timeouts, fallbacks; SLOs for AI features; graceful degradation.
- Resources: [Claude prompt caching docs](https://docs.claude.com/en/docs/build-with-claude/prompt-caching); [Google SRE book](https://sre.google/sre-book/table-of-contents/)

**10.4 Model change management**
- Why: provider model upgrades and deprecations break behaviour; this is a recurring PM task.
- Depth: Working knowledge.
- Subtopics: deprecation schedules; regression testing on the golden set before switching; prompt re-tuning per model; behaviour drift without a version change; contract terms on model availability; communication to users and risk functions.
- Resources: [Hamel Husain, evals FAQ](https://hamel.dev/blog/posts/evals-faq/); [Claude pricing and model docs](https://docs.claude.com/en/docs/about-claude/pricing)

**10.5 Incident management for AI systems**
- Why: harmful outputs and agent mis-actions need a defined response.
- Depth: Working knowledge.
- Subtopics: AI incident definition and severity; detection (monitors, user reports); containment (kill switch, feature flag, fallback to human); root-cause analysis with traces; regulator and customer notification duties; post-incident eval additions.
- Resources: [NIST AI Risk Management Framework](https://www.nist.gov/itl/ai-risk-management-framework); [Google SRE book](https://sre.google/sre-book/table-of-contents/)

### Inferences
- D8 (agents) and D9 (prototyping) are where a BA / PO background gives least prior coverage and where interviews now probe hardest, so they get the largest hour allocations after evals.
- Tool names in D9 will date quickly. The durable skill is the category distinction (prompt-to-app builder vs coding agent vs playground) and the habit of shipping a working artefact.
- For a banking learner, 8.9 (autonomy and control specification) maps directly onto existing skills in authorisation matrices, maker-checker and limits; it is a natural portfolio artefact.

### Gaps
- I did not verify in this session the current governance home or version of MCP and A2A (for example, foundation stewardship), so no claim is made.
- Product Faculty's "AI Product Stack" module content (10 items) was not visible, so I could not confirm exactly which stack layers it teaches.
- No authoritative single source was found for a standard AI PRD template; the Aakash Gupta post is practitioner opinion and may be partly paywalled.

---

## Key question 4: Quality — evals, observability, experimentation, AI product metrics

### Takeaway
Evals are the most consistently required AI PM skill in 2026 syllabi, job postings and interview guides. The accepted method is error analysis on real traces first, then targeted automated evaluators (code checks and validated LLM judges), then online monitoring and experiments, with humans calibrating the judges.

### Cited Findings
- Product School dedicates a module to "stacking eval layers" and building a human eval rubric "that sets the deployment bar" — [Product School](https://productschool.com/certifications/ai-product-management)
- AI Product Academy runs three eval sessions plus an evals AMA within a one-week bootcamp, and a separate "Measuring Success in AI Products" session — [Maven](https://maven.com/marily-nika/ai-pm-bootcamp)
- An OKX senior PM role is defined around owning "the evaluation, testing, and feedback infrastructure that decides whether an AI output is good enough to auto-publish" (per search-result summary) — [OKX posting](https://jobs.theblockchainassociation.org/companies/okx/jobs/88280532-senior-product-manager-multilingual-ai-and-evals)
- Interview-prep sources list "how would you design an evals suite for this AI product?" as a standard question; one author claims candidates who freeze on eval design are typically rejected (single-author claim) — [Exponent](https://www.tryexponent.com/blog/ai-product-manager-interview-questions); [KORE1](https://www.kore1.com/ai-product-manager-interview-questions-2026/)
- The OWASP GenAI Security Project's guidance and Hamel Husain's and Shreya Shankar's course are the practitioner references for eval method; the Maven course page is live — [Maven](https://maven.com/parlance-labs/evals)

### Taxonomy

#### D11. AI evaluations (about 22 hours)

**11.1 Why evals, and the eval mindset**
- Why: without evals, quality is opinion and every change is a gamble.
- Depth: Working knowledge.
- Subtopics: vibe checks vs systematic evals; evals as the AI equivalent of tests plus product analytics; evals as the specification of "good"; the analyse-measure-improve loop; eval-driven development; the three gulfs (comprehension, specification, generalisation); common mistakes (generic metrics, starting with tools, outsourcing judgement).
- Resources: [Hamel Husain, Your AI product needs evals](https://hamel.dev/blog/posts/evals/); [Lenny's Newsletter, Beyond vibe checks: a PM's complete guide to evals](https://www.lennysnewsletter.com/p/beyond-vibe-checks-a-pms-complete); [Lenny's Newsletter, Why AI evals are the hottest new skill](https://www.lennysnewsletter.com/p/why-ai-evals-are-the-hottest-new-skill)

**11.2 Error analysis**
- Why: the highest-return activity in AI product work and the one PMs are best placed to do.
- Depth: Hands-on (review at least 100 traces).
- Subtopics: collecting or generating traces; open coding (free-text notes on failures); axial coding (grouping into a failure taxonomy); counting and prioritising failure modes; theoretical saturation; a single accountable domain expert; custom annotation views; separating specification failures from generalisation failures.
- Resources: [Hamel Husain, evals FAQ](https://hamel.dev/blog/posts/evals-faq/); [Hamel Husain, field guide to rapidly improving AI products](https://hamel.dev/blog/posts/field-guide/)

**11.3 Eval datasets and golden sets**
- Why: the reusable asset that makes regression testing possible.
- Depth: Hands-on (build a set of 50 to 100 cases).
- Subtopics: golden dataset with reference answers or criteria; sourcing from production, experts and synthetic generation; coverage dimensions (persona, intent, difficulty, language, edge and adversarial cases); dataset versioning; train / dev / test separation for judge prompts; refresh cadence; avoiding leakage.
- Resources: [Hamel Husain, evals FAQ](https://hamel.dev/blog/posts/evals-faq/); [OpenAI evals guide](https://platform.openai.com/docs/guides/evals)

**11.4 Evaluator types**
- Why: choosing the cheapest reliable check for each failure mode.
- Depth: Working knowledge.
- Subtopics: code-based / deterministic checks (schema, regex, contains, length, tool-call correctness); reference-based metrics (exact match; BLEU / ROUGE and why they are weak for open-ended output); LLM-as-judge; human review; binary pass / fail vs Likert scales (why binary is preferred); rubric design; pairwise comparison; unit-test-style assertions vs end-to-end task evals.
- Resources: [Eugene Yan, Evaluating LLM evaluators](https://eugeneyan.com/writing/llm-evaluators/); [Anthropic, Demystifying evals for AI agents](https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents)

**11.5 LLM-as-judge and judge validation**
- Why: the standard way to scale subjective evaluation; unvalidated judges give false confidence.
- Depth: Hands-on (write and validate one judge).
- Subtopics: judge prompt design (one criterion, clear definition, examples, pass / fail with critique); aligning judge to human labels; agreement measures (true positive rate, true negative rate, Cohen's kappa); criteria drift; judge bias (position, verbosity, self-preference); correcting metrics for judge error; cost of judging.
- Resources: [Hamel Husain, Creating an LLM-as-judge that drives business results](https://hamel.dev/blog/posts/llm-judge/); paper: [Who validates the validators? (Shankar et al.)](https://arxiv.org/abs/2404.12272)

**11.6 Human review and annotation operations**
- Why: humans remain the ground truth; in regulated work they are also a control.
- Depth: Working knowledge.
- Subtopics: reviewer guidelines; inter-rater agreement; sampling strategies (random, stratified, uncertainty-based, failure-triggered); review tooling; expert vs crowd review; reviewer fatigue and automation bias; cost model for review.
- Resources: [Hamel Husain, field guide](https://hamel.dev/blog/posts/field-guide/); [Google PAIR People + AI Guidebook](https://pair.withgoogle.com/guidebook/)

**11.7 Offline vs online evals**
- Why: both are needed; they answer different questions.
- Depth: Working knowledge.
- Subtopics: offline (pre-release regression on fixed sets, CI gates); online (live traffic scoring, sampled judging, guardrail triggers, user-signal metrics); production monitoring as continuous evaluation; closing the loop from online failures to offline cases.
- Resources: [Anthropic, Demystifying evals for AI agents](https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents); [Lenny's Newsletter, Building eval systems that improve your AI product](https://www.lennysnewsletter.com/p/building-eval-systems-that-improve)

**11.8 Evaluating RAG, agents and multi-turn conversations**
- Why: these need different units of analysis from single responses.
- Depth: Working knowledge.
- Subtopics: RAG (retrieval vs generation metrics, see 7.3); agents (task completion / outcome, trajectory and step efficiency, tool selection and argument correctness, recovery from errors, cost per task, transition-failure matrices); multi-turn (session-level goal completion, simulated users); non-determinism (multiple trials, pass rates such as pass@k and consistency across runs); eval environments and graders.
- Resources: [Anthropic, Demystifying evals for AI agents](https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents); [Hamel Husain, evals FAQ](https://hamel.dev/blog/posts/evals-faq/)

**11.9 Guardrails**
- Why: runtime checks that block or correct bad inputs and outputs; distinct from evals, which measure.
- Depth: Working knowledge.
- Subtopics: input guardrails (prompt-injection and jailbreak detection, topic restriction, PII detection); output guardrails (toxicity, groundedness, policy compliance, format validation); deterministic vs model-based guardrails; latency and false-positive cost; fail-open vs fail-closed; guardrails vs evals vs monitoring; layered defence.
- Resources: [OpenAI, A practical guide to building agents (PDF)](https://cdn.openai.com/business-guides-and-resources/a-practical-guide-to-building-agents.pdf); [Anthropic, Constitutional Classifiers](https://www.anthropic.com/research/constitutional-classifiers)

**11.10 Eval tooling landscape**
- Why: a PM should be able to use one tool and compare vendors.
- Depth: Awareness, with hands-on use of one tool.
- Subtopics: tracing and eval platforms as a category (open-source and commercial); spreadsheets and notebooks as a legitimate starting point; build vs buy for annotation tools; what to look for (trace viewing, dataset management, judge alignment, CI integration, cost).
- Resources: [Langfuse docs](https://langfuse.com/docs); [Arize Phoenix docs](https://arize.com/docs/phoenix); [Braintrust docs](https://www.braintrust.dev/docs)

#### D12. Observability, experimentation and AI product metrics (about 10 hours)

**12.1 Observability and tracing**
- Why: you cannot analyse errors or explain an incident without traces.
- Depth: Working knowledge.
- Subtopics: traces, spans, sessions; logging prompts, retrieved context, tool calls, outputs, tokens, latency, cost; OpenTelemetry GenAI semantic conventions; PII handling in logs; dashboards and alerts; drift detection; audit-grade logging for regulated decisions.
- Resources: [OpenTelemetry GenAI semantic conventions](https://opentelemetry.io/docs/specs/semconv/gen-ai/); [LangSmith docs](https://docs.smith.langchain.com/); [Langfuse docs](https://langfuse.com/docs)

**12.2 Experimentation and A/B testing for non-deterministic systems**
- Why: offline gains often fail to move user outcomes; experiments settle it.
- Depth: Working knowledge.
- Subtopics: A/B test basics (hypothesis, randomisation unit, sample size, power, significance, guardrail metrics); extra variance from model non-determinism; testing prompts, models and retrieval settings; interleaving for ranking; holdouts for long-term effect; novelty effects; cost and latency as experiment metrics; offline-to-online correlation; multi-armed bandits; when not to A/B (low traffic, high-risk actions).
- Resources: [Trustworthy Online Controlled Experiments (Kohavi et al.)](https://experimentguide.com/); [Lenny's Newsletter, the ultimate guide to A/B testing](https://www.lennysnewsletter.com/p/the-ultimate-guide-to-ab-testing)

**12.3 AI product metrics framework**
- Why: "how would you measure success for this AI feature?" is a standard interview question.
- Depth: Hands-on (write a metrics plan).
- Subtopics, by layer:
  - Quality: task success rate; accuracy / correctness; groundedness and hallucination rate; pass rate on evals; refusal and over-refusal rate; safety violation rate.
  - Experience: latency (time to first token, total time); edit rate / acceptance rate; retry and regeneration rate; thumbs ratio; conversation length to resolution; abandonment.
  - Adoption and engagement: activation; feature adoption; weekly active users of the AI feature; retention; depth of use; share of work delegated.
  - Trust: override rate; escalation to human; verification behaviour; complaint rate; appropriate reliance (neither over- nor under-trust).
  - Business: containment / deflection rate; time saved; cost per resolved task; conversion; revenue; ROI.
  - Cost: tokens per task; cost per request; cache hit rate; gross margin per user.
  - Agent-specific: autonomous completion rate; steps and tool calls per task; human interventions per task; error recovery rate.
  - North-star and counter-metrics; leading vs lagging indicators.
- Resources: [Product School AIPC syllabus (metrics module)](https://productschool.com/certifications/ai-product-management); [Google PAIR People + AI Guidebook](https://pair.withgoogle.com/guidebook/); [Aakash Gupta, AI evals](https://www.news.aakashg.com/p/ai-evals)

**12.4 Launch criteria and quality bars**
- Why: someone must decide "good enough to ship"; that is the PM.
- Depth: Working knowledge.
- Subtopics: setting thresholds per failure mode by severity; comparison with the human baseline; risk-based acceptance; staged gates (internal, pilot, general availability); error budgets; sign-off with risk and compliance.
- Resources: [Hamel Husain, Your AI product needs evals](https://hamel.dev/blog/posts/evals/); [MAS Project MindForge](https://www.mas.gov.sg/schemes-and-initiatives/project-mindforge)

### Inferences
- Evals deserve the single largest time allocation (about 22 hours) and at least one hands-on artefact: a failure taxonomy from 100 traces, a golden set, and one validated LLM judge.
- A BA with compliance testing experience already understands sampling, test evidence and sign-off; the new skills are open-coding failure analysis and judge alignment.
- Guardrails (11.9) are placed under quality but are also a security and governance control; cross-reference with D15.

### Gaps
- No primary-source statistic was found on how often evals appear in AI PM interviews; the evidence is prep-site reporting and individual postings.
- A search summary cited an analysis of 604 PM postings (286 AI-native roles: 90% technical fluency, 73% AI agents, 53% model evaluations), but the summary did not make clear which linked page it came from, so I could not attribute it and it is not listed as a cited finding.
- I did not re-read the Hamel Husain and Lenny's Newsletter posts in this session; subtopic wording in 11.1 to 11.5 follows my prior knowledge of them. Some Lenny's and Aakash Gupta posts are partly paywalled.

---

## Key question 5: Business — unit economics, pricing, strategy and moats, GTM, ROI, competition, roadmaps under capability uncertainty

### Takeaway
AI changes product economics because marginal cost per use is non-zero and variable, so PMs need a token-level cost model, a pricing model that tracks value (usage or outcome), and a roadmap that assumes models will improve and get cheaper. This area is thinly covered in current syllabi and must be learned mainly from investor and practitioner writing.

### Cited Findings
- Product Faculty's bundle includes an AI Product Strategy certification described as turning "data, distribution, and feedback loops into defensible AI moats" (from search snippet of the Maven page) — [Maven](https://maven.com/product-faculty/ai-product-management-certification)
- AI Product Academy includes modules on defining AI product strategy, OKRs and strategic roadmaps — [Maven](https://maven.com/marily-nika/ai-pm-bootcamp)
- Reforge AI Strategy is described as helping product leaders rethink how they compete in an AI market — [Reforge help centre](https://reforge.helpscoutdocs.com/article/224-introduction-to-reforges-ai-courses-ai-foundations-mastering-ai-and-ai-strategy)
- An AI71 posting says the PM should understand how AI products fail: "hallucination, drift, latency, cost, prompt injection" (per search-result summary) — [AI71 posting](https://job-boards.eu.greenhouse.io/ai71/jobs/4933311101)

### Taxonomy

#### D13. AI business, economics and strategy (about 14 hours)

**13.1 Unit economics and token cost modelling**
- Why: AI features can lose money per use; PMs own the margin.
- Depth: Hands-on (build a spreadsheet cost model).
- Subtopics: cost per request = (input tokens x input price) + (output tokens x output price) + reasoning tokens + tool and retrieval costs; cached-input discounts; batch discounts; agent cost multiplication (many calls per task); cost per task and per resolved outcome; cost per user per month; gross margin; cost drivers and levers (model tier, routing, caching, prompt length, output length, context pruning); sensitivity analysis; cost of human review; infrastructure for self-hosted models (GPU hours, utilisation).
- Resources: [Claude pricing](https://docs.claude.com/en/docs/about-claude/pricing); [OpenAI API pricing](https://openai.com/api/pricing/); [Claude prompt caching docs](https://docs.claude.com/en/docs/build-with-claude/prompt-caching)

**13.2 Cost trends and what they imply**
- Why: pricing and roadmap decisions depend on falling inference prices.
- Depth: Awareness.
- Subtopics: price decline per unit of capability; why total spend can still rise (more tokens per task, reasoning, agents); Jevons-style demand growth; designing for next year's price and capability.
- Resources: [a16z, LLMflation](https://a16z.com/llmflation-llm-inference-cost/); [Stanford AI Index](https://hai.stanford.edu/ai-index)

**13.3 AI pricing and packaging models**
- Why: seat pricing breaks when AI does the work of the seat.
- Depth: Working knowledge.
- Subtopics: seat-based; usage / consumption (credits, tokens, tasks); hybrid (seat plus credits); outcome-based (per resolution, per successful task); agent-as-worker pricing; freemium and rate-limited tiers; AI add-on vs bundled; value metric selection; margin protection (caps, fair-use, overage); enterprise commitments; predictability vs alignment trade-off; pricing communication. [OUTDATED]: assuming per-seat SaaS pricing is the default for AI products.
- Resources: [Bessemer, The AI pricing and monetization playbook](https://www.bvp.com/atlas/the-ai-pricing-and-monetization-playbook)

**13.4 AI strategy and defensibility (moats)**
- Why: "what stops the model provider or an incumbent from doing this?" is a standard strategy question.
- Depth: Working knowledge.
- Subtopics: layers of the stack (compute, models, infrastructure, applications) and where value accrues; wrapper critique; moats (proprietary data and feedback loops, workflow integration and system-of-record position, distribution, trust and compliance, switching costs, network effects, brand, eval and domain know-how); model commoditisation; incumbent vs startup advantage; platform risk; compounding advantage from a data flywheel.
- Resources: [a16z, Who owns the generative AI platform?](https://a16z.com/who-owns-the-generative-ai-platform/); [Sequoia, Generative AI's Act o1](https://www.sequoiacap.com/article/generative-ais-act-o1/)

**13.5 Roadmapping under model-capability uncertainty**
- Why: capabilities shift within a planning cycle; static feature roadmaps go stale.
- Depth: Working knowledge.
- Subtopics: build for the model that will exist in 6 to 12 months; avoid over-investing in scaffolding the next model makes unnecessary; capability bets vs commitments; outcome-based and Now / Next / Later roadmaps; re-evaluating on each model release with your evals; option value and reversible decisions; deprecation risk; communicating probabilistic timelines to executives.
- Resources: [Lenny's Newsletter, counterintuitive advice for building AI products](https://www.lennysnewsletter.com/p/counterintuitive-advice-for-building-ai-products); [METR, task-horizon measurement](https://metr.org/blog/2025-03-19-measuring-ai-ability-to-complete-long-tasks/)

**13.6 Business cases and ROI**
- Why: required for funding in any bank.
- Depth: Hands-on (write one).
- Subtopics: benefit types (cost avoidance, productivity, revenue, risk reduction, customer experience); baseline measurement; attribution; time-to-value; full cost (build, run, review, governance, change management); productivity-gain pitfalls (time saved is not headcount saved); pilot-to-production drop-off; risk-adjusted value; payback and NPV.
- Resources: [Bain Technology Report](https://www.bain.com/insights/topics/technology-report/); [Stanford AI Index](https://hai.stanford.edu/ai-index)

**13.7 Go-to-market for AI products**
- Why: trust, proof and change management dominate enterprise AI sales.
- Depth: Working knowledge.
- Subtopics: positioning around outcomes rather than "AI-powered"; demo-to-production expectation gap; proof-of-concept and pilot design with success criteria; security and compliance questionnaires; land-and-expand; forward-deployed / solutions teams; product-led growth for AI tools; onboarding for probabilistic products; launch communications about limitations; customer education; distribution through AI assistants and agent ecosystems.
- Resources: [Sequoia, Generative AI's Act o1](https://www.sequoiacap.com/article/generative-ais-act-o1/); [SVPG on AI product management](https://www.svpg.com/ai-product-management/)

**13.8 Competitive and market analysis**
- Why: the field moves monthly; PMs need a repeatable scan.
- Depth: Working knowledge.
- Subtopics: mapping competitors by stack layer and autonomy level; tracking model-provider roadmaps as competitors and suppliers; feature parity vs differentiation; benchmarking competitor quality with your own eval set; reading funding and adoption signals; teardown method for AI products.
- Resources: [State of AI Report](https://www.stateof.ai/); [Artificial Analysis](https://artificialanalysis.ai/)

**13.9 Enterprise adoption and change management**
- Why: internal AI products fail on adoption more often than on technology.
- Depth: Working knowledge.
- Subtopics: workflow redesign vs bolt-on; champions and training; AI literacy programmes; usage policy; measuring adoption; workforce impact and role redesign; operating model (centre of excellence, federated); shadow AI.
- Resources: [Bain Technology Report](https://www.bain.com/insights/topics/technology-report/); [MAS Project MindForge](https://www.mas.gov.sg/schemes-and-initiatives/project-mindforge)

### Inferences
- A spreadsheet token-cost model (13.1) is a strong portfolio artefact for a banking candidate because it shows commercial judgement that most course graduates lack.
- Pricing content (13.3) should be learned as a set of trade-offs; published playbooks are vendor and investor opinion, and no empirical consensus exists on which model wins.
- Outcome-based pricing has a direct parallel in payments (per-transaction and success-based fees), which is an angle this learner can use in interviews.

### Gaps
- No verified data on prevailing AI pricing-model shares or on realised enterprise ROI was collected in this session; the resources listed are opinion and survey material.
- I did not re-read the Bessemer and a16z posts here; the subtopics reflect prior knowledge of them.
- No source was found that teaches roadmapping under capability uncertainty as a formal framework; 13.5 is assembled from practitioner advice.

---

## Key question 6: UX — AI UX patterns, human-in-the-loop, trust and explainability, conversational and agentic UX, failure states

### Takeaway
AI UX is taught through two long-standing free references (Google PAIR Guidebook and Microsoft's Guidelines for Human-AI Interaction / HAX Toolkit) plus newer pattern libraries, with agentic UX (approvals, progress visibility, undo) as the 2026 addition. Only Duke's programme gives it a full course; cohort courses treat it within prototyping and agent modules.

### Cited Findings
- Duke's "Human Factors in AI" (17 hours) covers human-centred design for AI products and building systems that support user trust — [Coursera](https://www.coursera.org/specializations/ai-product-management-duke)
- AI Product Academy includes a case study session "Conversationality as a Product" — [Maven](https://maven.com/marily-nika/ai-pm-bootcamp)
- Product School's agent module has learners define autonomy, checkpoints and boundaries in an "agent control panel" — [Product School](https://productschool.com/certifications/ai-product-management)
- IMDA's agentic framework stresses that humans remain accountable for agent actions and requires human oversight that can override or review agent actions (per search-result summary of IMDA and law-firm sources) — [IMDA framework PDF](https://www.imda.gov.sg/-/media/imda/files/about/emerging-tech-and-research/artificial-intelligence/mgf-for-agentic-ai.pdf)

### Taxonomy

#### D14. AI user experience (about 10 hours)

**14.1 Human-AI interaction principles**
- Why: the baseline design checklist interviewers expect you to know.
- Depth: Working knowledge.
- Subtopics: Microsoft's 18 Guidelines for Human-AI Interaction (initially, during interaction, when wrong, over time); PAIR chapters (user needs, data, mental models, explainability and trust, feedback and control, errors and graceful failure); setting expectations about capability and limits; designing for probabilistic output.
- Resources: [Google PAIR People + AI Guidebook](https://pair.withgoogle.com/guidebook/); [Microsoft HAX Toolkit](https://www.microsoft.com/en-us/haxtoolkit/); [Guidelines for Human-AI Interaction (paper)](https://www.microsoft.com/en-us/research/publication/guidelines-for-human-ai-interaction/)

**14.2 AI UX pattern library**
- Why: gives concrete options beyond "add a chatbot".
- Depth: Working knowledge.
- Subtopics: interaction modes (chat, inline assist / copilot, command palette, generative UI, ambient / proactive, background agent, voice); input patterns (suggested prompts, templates, attachments, context selection); output patterns (streaming, citations, structured cards, artifacts / canvas, diff views); control patterns (regenerate, edit, stop, model or mode selection, memory controls); when chat is the wrong interface.
- Resources: [Shape of AI pattern library](https://www.shapeof.ai/); [Nielsen Norman Group AI articles](https://www.nngroup.com/topic/ai/)

**14.3 Human-in-the-loop design**
- Why: the main control for high-stakes actions and a regulatory expectation.
- Depth: Hands-on (design an approval flow).
- Subtopics: human-in-the-loop vs on-the-loop vs out-of-the-loop; approval gates by risk and reversibility; review queues and sampling; maker-checker with AI as maker; escalation and handoff to a human agent with context; reviewer workload and automation bias; rubber-stamping risk; designing meaningful rather than nominal oversight.
- Resources: [Google PAIR People + AI Guidebook](https://pair.withgoogle.com/guidebook/); [IMDA Model AI Governance Framework for Agentic AI (PDF)](https://www.imda.gov.sg/-/media/imda/files/about/emerging-tech-and-research/artificial-intelligence/mgf-for-agentic-ai.pdf)

**14.4 Trust, transparency and explainability in the interface**
- Why: users must rely on AI the right amount; regulators require disclosure.
- Depth: Working knowledge.
- Subtopics: calibrated trust (over-reliance vs under-reliance); AI disclosure and labelling; citations and source links; confidence and uncertainty communication (and why raw confidence scores mislead); showing reasoning or steps; explanation types (why this result, what data, how to change it); onboarding that sets limits; consent for data use and memory.
- Resources: [Google PAIR People + AI Guidebook](https://pair.withgoogle.com/guidebook/); [Microsoft HAX Toolkit](https://www.microsoft.com/en-us/haxtoolkit/)

**14.5 Conversational UX**
- Why: chat and voice are the most common AI surfaces in banking service.
- Depth: Working knowledge.
- Subtopics: persona and tone; turn-taking; clarifying questions vs acting; grounding and repair; context carry-over; multilingual and code-switching users; voice latency and interruption; handoff to human; conversation-level success measures; accessibility.
- Resources: [Nielsen Norman Group AI articles](https://www.nngroup.com/topic/ai/); [Shape of AI](https://www.shapeof.ai/)

**14.6 Agentic UX**
- Why: delegation changes the interaction from "ask and read" to "assign and supervise".
- Depth: Working knowledge.
- Subtopics: goal and constraint capture; plan preview and approval; progress and activity visibility; interruptibility and steering mid-task; permission prompts and scopes; undo, rollback and reversibility; receipts and audit trail of actions taken; notifications for long-running tasks; spending and action limits; multi-agent status views; trust-building through gradual autonomy.
- Resources: [Anthropic, Building effective agents](https://www.anthropic.com/engineering/building-effective-agents); [Shape of AI](https://www.shapeof.ai/)

**14.7 Failure-state and error design**
- Why: AI will be wrong; the product must fail safely and usefully.
- Depth: Hands-on (map failure states for one feature).
- Subtopics: failure taxonomy (wrong answer, no answer, refusal, timeout, partial completion, tool failure, unsafe output); graceful degradation and fallbacks; "I don't know" behaviour; easy correction and feedback; recovering context after an error; latency handling (streaming, skeletons, progress); user-facing error copy; reporting harmful output.
- Resources: [Google PAIR People + AI Guidebook](https://pair.withgoogle.com/guidebook/); [Microsoft HAX Toolkit](https://www.microsoft.com/en-us/haxtoolkit/)

**14.8 Feedback collection design**
- Why: UX is where the data flywheel is instrumented.
- Depth: Working knowledge.
- Subtopics: explicit vs implicit signals; low-friction feedback placement; reason codes; capturing corrections as labelled data; closing the loop with users; avoiding biased feedback samples.
- Resources: [Google PAIR People + AI Guidebook](https://pair.withgoogle.com/guidebook/)

### Inferences
- The PAIR Guidebook and the HAX Toolkit predate LLM agents, yet remain the references most often cited; they should be studied first and then extended with agentic patterns (14.6).
- Human-in-the-loop design (14.3) is where a compliance and operations background transfers most directly (maker-checker, four-eyes, exception queues).

### Gaps
- I found no single authoritative, free reference dedicated to agentic UX patterns; 14.6 is assembled from engineering guidance and pattern libraries.
- I did not verify whether the PAIR Guidebook has been revised for generative AI or agents since its last major update.

---

## Key question 7: Risk — responsible AI, fairness, privacy, security, hallucination mitigation, model risk, governance frameworks, regulation, IP

### Takeaway
The regulatory baseline moved materially in 2026: the EU's Digital Omnibus on AI pushed high-risk obligations to December 2027 and August 2028, MAS finalised binding-expectation AI risk guidelines effective 7 October 2027, the US agencies replaced SR 11-7 with SR 26-2, the CBUAE issued its first AI guidance note, and OWASP published a 2026 LLM Top 10 alongside its agentic Top 10. Course syllabi barely cover any of this, so the learner should work from the primary documents listed here.

### Cited Findings

**EU AI Act (Regulation (EU) 2024/1689)**
- Prohibited practices and AI literacy obligations applied from 2 February 2025; governance rules and general-purpose AI model obligations applied from 2 August 2025 — [European Commission](https://digital-strategy.ec.europa.eu/en/policies/regulatory-framework-ai)
- From 2 August 2026 the AI Office and Member State authorities handle implementation, supervision and enforcement; the Commission page says transparency rules come into effect in August 2026 — [European Commission](https://digital-strategy.ec.europa.eu/en/policies/regulatory-framework-ai)
- The AI Omnibus was proposed on 19 November 2025, reached political agreement on 7 May 2026 and entered into force on 27 July 2026 — [European Commission](https://digital-strategy.ec.europa.eu/en/policies/regulatory-framework-ai)
- Under the Omnibus, Annex III stand-alone high-risk obligations apply from 2 December 2027 (previously 2 August 2026) and Annex I product-embedded high-risk obligations from 2 August 2028 — [European Commission](https://digital-strategy.ec.europa.eu/en/policies/regulatory-framework-ai); [Orrick](https://www.orrick.com/en/Insights/2026/07/EU-AI-Act-Update-Digital-Omnibus-Finalizes-8-Compliance-Changes)
- A new prohibition covering "nudification" and CSAM-generating AI applies from 2 December 2026 — [European Commission](https://digital-strategy.ec.europa.eu/en/policies/regulatory-framework-ai)
- Article 50(2) transparency (machine-readable marking of AI-generated content) applies to generative systems placed on the market before August 2026 from 2 December 2026; public-authority obligations are due 2 August 2030 — [Orrick](https://www.orrick.com/en/Insights/2026/07/EU-AI-Act-Update-Digital-Omnibus-Finalizes-8-Compliance-Changes)
- Other Omnibus changes: wider legal basis for processing sensitive data for bias detection (Article 10(5)), a "small mid-cap" relief category, exclusive AI Office supervision over certain GPAI-based systems, and a requirement that providers register systems in the EU high-risk database even where they claim an exemption — [Orrick](https://www.orrick.com/en/Insights/2026/07/EU-AI-Act-Update-Digital-Omnibus-Finalizes-8-Compliance-Changes); [Gibson Dunn](https://www.gibsondunn.com/eu-ai-act-omnibus-agreement)

**Singapore**
- MAS published the Guidelines on Artificial Intelligence Risk Management on 7 October 2026; they take effect on 7 October 2027 and apply to all financial institutions and all forms of AI technologies, with approaches tailored to risk profile — [MAS](https://www.mas.gov.sg/regulation/guidelines/guidelines-on-artificial-intelligence-risk-management-for-financial-institutions)
- Law-firm summaries of the final Guidelines report: board and senior management accountability, AI inventories, and controls covering data governance, cybersecurity, testing, human oversight, monitoring and change management; the final text no longer proposes a dedicated AI committee — [Allen & Gledhill](https://www.allenandgledhill.com/sg/publication/articles/34686/mas-publishes-ai-risk-management-guidelines-setting-out-supervisory-expectations-on-responsible-ai-adoption)
- MAS issued the FEAT principles (Fairness, Ethics, Accountability, Transparency) in 2018; the Veritas initiative was set up to operationalise them — [MAS FEAT](https://www.mas.gov.sg/publications/monographs-or-information-paper/2018/feat); [MAS Veritas](https://www.mas.gov.sg/schemes-and-initiatives/veritas)
- Project MindForge phase 2 concluded on 20 March 2026 with the MindForge AI Risk Management Toolkit (Executive Handbook, Operationalisation Handbook, implementation examples), developed with a consortium of 24 institutions and covering traditional, generative and agentic AI — [MAS media release](https://www.mas.gov.sg/news/media-releases/2026/mas-partners-industry-to-develop-ai-risk-management-toolkit-for-the-financial-sector); [MAS Project MindForge](https://www.mas.gov.sg/schemes-and-initiatives/project-mindforge)
- MAS published an information paper on AI model risk management in 2024 — [MAS](https://www.mas.gov.sg/publications/monographs-or-information-paper/2024/artificial-intelligence-model-risk-management)
- IMDA launched the Model AI Governance Framework for Agentic AI on 22 January 2026 at the World Economic Forum; it has four dimensions (assess and bound risks upfront; make humans meaningfully accountable; implement technical controls; enable end-user responsibility, as summarised in law-firm coverage) and was updated on 20 May 2026 (version 1.5) to add access controls, guardrails, human approvals, logging and monitoring, multi-agent risks and platform-vs-developer roles — [IMDA press release](https://www.imda.gov.sg/resources/press-releases-factsheets-and-speeches/press-releases/2026/new-model-ai-governance-framework-for-agentic-ai); [IMDA framework PDF](https://www.imda.gov.sg/-/media/imda/files/about/emerging-tech-and-research/artificial-intelligence/mgf-for-agentic-ai.pdf); [Baker McKenzie](https://www.bakermckenzie.com/en/insight/publications/2026/06/singapore-imda-updates-model-ai-governance-framework-for-agentic-ai)
- The Model AI Governance Framework for Generative AI is published by the AI Verify Foundation and IMDA — [AI Verify Foundation](https://aiverifyfoundation.sg/resources/mgf-gen-ai/)

**India**
- RBI's FREE-AI Committee Report was published on 13 August 2025. It sets seven Sutras (Trust is the Foundation; People First; Innovation over Restraint; Fairness and Equity; Accountability; Understandable by Design; Safety, Resilience and Sustainability) and 26 recommendations under six pillars (Infrastructure, Policy, Capacity; Governance, Protection, Assurance) — [RBI](https://rbi.org.in/Scripts/PublicationReportDetails.aspx?ID=1306)
- FREE-AI recommendations include a board-approved AI policy for regulated entities, an AI innovation sandbox, extending product approval, consumer protection and audit to AI, stronger incident reporting, and disclosure to customers when they deal with AI — [RBI](https://rbi.org.in/Scripts/PublicationReportDetails.aspx?ID=1306)
- The Digital Personal Data Protection Rules, 2025 were notified in mid-November 2025 (gazette 13 November, published 14 November) with phased commencement: procedural rules and the Data Protection Board immediately, consent-manager rules after 12 months, and the main substantive obligations after 18 months (May 2027) — [AZB & Partners](https://www.azbpartners.com/bank/update-indias-digital-personal-data-protection-framework-comes-into-effect/); [PIB document](https://static.pib.gov.in/WriteReadData/specificdocs/documents/2025/nov/doc20251117695301.pdf)

**UAE**
- CBUAE issued a Guidance Note on consumer protection and responsible adoption and use of AI and ML by licensed financial institutions in February 2026 (Pinsent Masons dates publication to 11 February; the press release coverage is dated 23 February). It expects documented, proportionate AI governance frameworks, board and senior-management accountability, and non-discriminatory outcomes; commentators describe it as non-binding guidance that will inform supervision — [CBUAE press release](https://www.centralbank.ae/en/news-and-publications/news-and-insights/press-release/cbuae-issues-guidance-note-to-protect-consumers-and-ensure-responsible-use-of-artificial-intelligence-in-the-financial-sector/) (bot-blocked); [Pinsent Masons](https://www.pinsentmasons.com/out-law/news/uae-central-bank-responsible-ai-guidance-financial-sector)
- DIFC Regulation 10 (personal data processed through autonomous and semi-autonomous systems) took effect on 1 September 2023; a certification regime was expected in 2026 — [Mayer Brown](https://www.mayerbrown.com/en/insights/publications/2026/01/ai-regulation-in-the-difc-personal-data-processed-through-autonomous-and-semi-autonomous-systems)
- ADGM has not introduced AI-specific regulation equivalent to Regulation 10; the UAE has no comprehensive AI law and relies on its 2018 National AI Strategy (target: global AI leadership by 2031) and the 2024 UAE Charter for AI — [CMS](https://cms.law/en/are/legal-updates/navigating-ai-in-the-uae-a-financial-services-perspective)

**United States model risk guidance**
- On 17 April 2026 the Federal Reserve, OCC and FDIC issued revised model risk management guidance (Fed SR 26-2, OCC Bulletin 2026-13). It supersedes SR 11-7 and rescinds OCC Bulletin 2011-12 and the 2021 interagency statement on BSA/AML model risk management; it is more principles-based, and the agencies plan a request for information on banks' use of AI including generative and agentic AI — [Federal Reserve SR 26-2](https://www.federalreserve.gov/supervisionreg/srletters/sr2602.htm); [OCC Bulletin 2026-13](https://www.occ.gov/news-issuances/bulletins/2026/bulletin-2026-13.html); [KPMG](https://kpmg.com/us/en/articles/2026/model-risk-management-revised-interagency-guidance-reg-alert.html)
- The old SR 11-7 URL on federalreserve.gov returned HTTP 404 on 8 December 2026 (my own check), consistent with its withdrawal.

**Security standards**
- OWASP Top 10 for Agentic Applications (released 9 December 2025): ASI01 Agent Goal Hijack; ASI02 Tool Misuse; ASI03 Identity and Privilege Abuse; ASI04 Agentic Supply Chain Vulnerabilities; ASI05 Unexpected Code Execution; ASI06 Memory and Context Poisoning; ASI07 Insecure Inter-Agent Communication; ASI08 Cascading Failures; ASI09 Human-Agent Trust Exploitation; ASI10 Rogue Agents — [OWASP GenAI Security Project](https://genai.owasp.org/2025/12/09/owasp-top-10-for-agentic-applications-the-benchmark-for-agentic-security-in-the-age-of-autonomous-ai/)
- OWASP announced a 2026 edition of the Top 10 for LLM Applications (announcement dated 1 September 2026) with updated rankings, Excessive Agency now ranked third, and a new donated Agent Control Standard (ACS) for runtime enforcement — [OWASP announcement](https://genai.owasp.org/2026/09/01/owasp-genai-security-project-unveils-2026-top-10-for-llm-applications-new-agent-control-standard-and-sponsors-as-community-tops-30000-members/); [OWASP LLM Top 10 2026](https://genai.owasp.org/top-10-for-llm-applications-2026/)

### Taxonomy

#### D15. Responsible AI, safety and security (about 12 hours)

**15.1 Responsible AI principles**
- Why: every employer and regulator frames expectations in these terms.
- Depth: Working knowledge.
- Subtopics: fairness, accountability, transparency, explainability, privacy, safety, reliability, human oversight, inclusiveness; principle-to-practice gap; responsible AI reviews and impact assessments; ethics boards; trade-offs between principles.
- Resources: [Microsoft Responsible AI](https://www.microsoft.com/en-us/ai/responsible-ai); [MAS FEAT principles](https://www.mas.gov.sg/publications/monographs-or-information-paper/2018/feat); [NIST AI RMF](https://www.nist.gov/itl/ai-risk-management-framework)

**15.2 Fairness and bias**
- Why: discrimination risk in credit, pricing, fraud and hiring is a legal exposure.
- Depth: Working knowledge.
- Subtopics: sources of bias (historical, representation, measurement, label, deployment); protected attributes and proxies; fairness definitions (demographic parity, equal opportunity, equalised odds, calibration) and their incompatibility; disparate treatment vs disparate impact; bias testing and mitigation (pre-, in-, post-processing); LLM-specific bias (stereotyping, language and dialect performance gaps); fairness monitoring.
- Resources: [Google ML Crash Course: fairness](https://developers.google.com/machine-learning/crash-course/fairness); [Fairlearn](https://fairlearn.org/); [MAS Veritas](https://www.mas.gov.sg/schemes-and-initiatives/veritas)

**15.3 Explainability and interpretability**
- Why: required for credit and compliance decisions and for model validation.
- Depth: Working knowledge.
- Subtopics: interpretable models vs post-hoc explanation; global vs local explanations; feature importance, SHAP, LIME, counterfactuals; reason codes; limits of explaining LLMs (stated reasoning is not a faithful explanation); documentation as transparency (model cards, system cards, datasheets); explanation for different audiences (customer, operator, validator, regulator).
- Resources: [Interpretable Machine Learning (Molnar, free book)](https://christophm.github.io/interpretable-ml-book/); [Google PAIR People + AI Guidebook](https://pair.withgoogle.com/guidebook/)

**15.4 Privacy**
- Why: personal and financial data make this a gating issue.
- Depth: Working knowledge.
- Subtopics: lawful basis and purpose limitation for AI use; training-data vs inference-data exposure; memorisation and leakage; PII in prompts, logs and memory; anonymisation, pseudonymisation, differential privacy (concept); data-subject rights and automated decision-making rights; privacy impact assessment; vendor data terms; cross-border transfer; GDPR, PDPA (Singapore), DPDP (India), UAE PDPL and DIFC / ADGM data protection as the relevant regimes.
- Resources: [NIST AI 600-1](https://nvlpubs.nist.gov/nistpubs/ai/NIST.AI.600-1.pdf); [PDPC Model AI Governance Framework](https://www.pdpc.gov.sg/help-and-resources/2020/01/model-ai-governance-framework)

**15.5 LLM and agent security**
- Why: prompt injection is unsolved and becomes severe once agents can act; a frequent interview topic.
- Depth: Working knowledge.
- Subtopics: direct and indirect prompt injection; jailbreaks; the "lethal trifecta" (private data access, exposure to untrusted content, ability to communicate externally); data exfiltration; system prompt leakage; insecure output handling; excessive agency; supply-chain risk (models, MCP servers, skills, plugins); data and model poisoning; vector and embedding weaknesses; unbounded consumption / denial of wallet; OWASP Top 10 for LLM Applications; OWASP Top 10 for Agentic Applications (ASI01 to ASI10); MITRE ATLAS; mitigations (least privilege, sandboxing, human approval for sensitive actions, input / output filtering, allow-lists, separation of trusted and untrusted content, monitoring). [OUTDATED]: citing the 2025 OWASP LLM Top 10 ordering as current; a 2026 edition exists.
- Resources: [OWASP Top 10 for LLM Applications 2026](https://genai.owasp.org/top-10-for-llm-applications-2026/); [OWASP Top 10 for Agentic Applications](https://genai.owasp.org/owasp-top-10-for-agentic-applications) (bot-blocked); [Simon Willison, The lethal trifecta](https://simonwillison.net/2025/Jun/16/the-lethal-trifecta/)

**15.6 Red teaming and adversarial testing**
- Why: required by most governance frameworks before launch of higher-risk systems.
- Depth: Awareness to working knowledge.
- Subtopics: red team vs eval vs penetration test; manual and automated red teaming; attack libraries; scope and rules of engagement; severity rating; fix-and-retest loop; continuous red teaming; third-party assessments.
- Resources: [MITRE ATLAS](https://atlas.mitre.org/); [Simon Willison, prompt injection series](https://simonwillison.net/series/prompt-injection/); [NIST AI 600-1](https://nvlpubs.nist.gov/nistpubs/ai/NIST.AI.600-1.pdf)

**15.7 Hallucination mitigation**
- Why: the most common objection from risk committees.
- Depth: Working knowledge.
- Subtopics: grounding with retrieval and citations; constrained and structured output; "answer only from provided context" instructions and abstention; verification steps (second-model checks, deterministic validation, tool-based fact lookup); confidence-based routing to humans; scope restriction; measuring hallucination rate with evals; residual risk communication.
- Resources: [Anthropic, Contextual Retrieval](https://www.anthropic.com/news/contextual-retrieval); [What we learned from a year of building with LLMs](https://www.oreilly.com/radar/what-we-learned-from-a-year-of-building-with-llms-part-i/)

**15.8 Content safety, misuse and societal risk**
- Why: consumer-facing products need abuse policies; awareness of the wider safety debate is expected at AI-native companies.
- Depth: Awareness.
- Subtopics: harmful content categories; usage policies; abuse monitoring; deepfakes and synthetic-media fraud; content provenance and watermarking (C2PA concept); child safety; frontier-model safety frameworks and system cards; alignment and misuse concerns; environmental footprint.
- Resources: [International AI Safety Report](https://www.gov.uk/government/publications/international-ai-safety-report-2025); [NIST AI 600-1](https://nvlpubs.nist.gov/nistpubs/ai/NIST.AI.600-1.pdf)

#### D16. Governance frameworks, regulation and IP (about 14 hours)

**16.1 NIST AI Risk Management Framework**
- Why: the most widely referenced voluntary framework; its vocabulary appears in bank policies.
- Depth: Working knowledge.
- Subtopics: four functions (Govern, Map, Measure, Manage); trustworthy AI characteristics; profiles; the Generative AI Profile (AI 600-1) and its GenAI risk list; playbook; mapping to internal controls.
- Resources: [NIST AI RMF](https://www.nist.gov/itl/ai-risk-management-framework); [NIST AI 600-1 (PDF)](https://nvlpubs.nist.gov/nistpubs/ai/NIST.AI.600-1.pdf); [NIST AI Resource Center](https://airc.nist.gov/)

**16.2 ISO/IEC 42001 and related standards**
- Why: the certifiable AI management system standard; increasingly asked for in vendor due diligence.
- Depth: Awareness.
- Subtopics: AI management system (AIMS) concept; plan-do-check-act; AI policy, roles, risk and impact assessment, lifecycle controls, supplier management; relationship to ISO 27001; certification; related standards (ISO/IEC 23894 risk management, ISO/IEC 42005 impact assessment).
- Resources: [ISO/IEC 42001](https://www.iso.org/standard/42001) (bot-blocked; the standard itself is paid, the overview page is free)

**16.3 AI governance operating model**
- Why: a PM must take a use case through the governance process.
- Depth: Working knowledge.
- Subtopics: AI policy and risk appetite; AI inventory / register; risk tiering and materiality; approval forums; three lines of defence; roles (owner, developer, validator, user); documentation set (use-case assessment, model / system card, data sheet, eval report, monitoring plan); third-party AI risk; periodic review; AI literacy obligations; audit readiness.
- Resources: [MAS Project MindForge (toolkit and handbooks)](https://www.mas.gov.sg/schemes-and-initiatives/project-mindforge); [NIST AI RMF](https://www.nist.gov/itl/ai-risk-management-framework)

**16.4 EU AI Act**
- Why: extraterritorial reach; the global reference point for risk-based AI law.
- Depth: Working knowledge (know tiers, roles, dates).
- Subtopics: risk tiers (prohibited, high-risk, transparency / limited risk, minimal); roles (provider, deployer, importer, distributor); high-risk areas in Annex III including creditworthiness assessment and credit scoring of natural persons (fraud detection is carved out) and life / health insurance pricing; high-risk obligations (risk management, data governance, technical documentation, logging, transparency, human oversight, accuracy / robustness / cybersecurity, conformity assessment, registration); GPAI model obligations and systemic-risk models; Article 50 transparency (chatbot disclosure, synthetic content marking, deepfake labelling); AI literacy (Article 4); penalties; timeline as amended by the 2026 Digital Omnibus (see Cited Findings). [OUTDATED]: any material stating that Annex III high-risk obligations apply from 2 August 2026; the date is now 2 December 2027.
- Resources: [European Commission AI Act page](https://digital-strategy.ec.europa.eu/en/policies/regulatory-framework-ai); [AI Act Explorer](https://artificialintelligenceact.eu/); [Official text on EUR-Lex](https://eur-lex.europa.eu/eli/reg/2024/1689/oj)

**16.5 Singapore AI governance**
- Why: target job market; MAS expectations are the most developed financial-sector AI regime in Asia.
- Depth: Working knowledge.
- Subtopics: MAS FEAT principles (2018); Veritas methodology and toolkit; MAS 2024 information paper on AI model risk management; MAS Guidelines on AI Risk Management (published 7 October 2026, effective 7 October 2027; scope, proportionality, board accountability, inventory, lifecycle controls); Project MindForge toolkit (Executive and Operationalisation Handbooks); IMDA Model AI Governance Framework (traditional AI), for Generative AI, and for Agentic AI (four dimensions; May 2026 update); AI Verify testing framework; PDPA and PDPC guidance on personal data in AI systems. [OUTDATED]: describing the MAS AI risk guidelines as "proposed" or "under consultation".
- Resources: [MAS Guidelines on AI Risk Management](https://www.mas.gov.sg/regulation/guidelines/guidelines-on-artificial-intelligence-risk-management-for-financial-institutions); [MAS Project MindForge](https://www.mas.gov.sg/schemes-and-initiatives/project-mindforge); [IMDA agentic AI framework (PDF)](https://www.imda.gov.sg/-/media/imda/files/about/emerging-tech-and-research/artificial-intelligence/mgf-for-agentic-ai.pdf)

**16.6 India AI and data governance**
- Why: home-market knowledge and a large fintech hiring market.
- Depth: Working knowledge.
- Subtopics: RBI FREE-AI report (seven Sutras, six pillars, 26 recommendations; board-approved AI policy; sandbox; disclosure; incident reporting); DPDP Act 2023 and DPDP Rules 2025 (consent, notice, data fiduciary and significant data fiduciary duties, consent managers, children's data, breach notification, phased commencement to May 2027); RBI digital lending and outsourcing directions as adjacent controls; IndiaAI governance guidelines (awareness).
- Resources: [RBI FREE-AI report](https://rbi.org.in/Scripts/PublicationReportDetails.aspx?ID=1306); [MeitY data protection framework](https://www.meity.gov.in/data-protection-framework); [PIB explainer on DPDP Rules (PDF)](https://static.pib.gov.in/WriteReadData/specificdocs/documents/2025/nov/doc20251117695301.pdf)

**16.7 UAE AI governance**
- Why: target job market.
- Depth: Working knowledge.
- Subtopics: UAE National AI Strategy 2031; UAE Charter for AI (2024); federal PDPL; CBUAE Guidance Note on AI / ML (February 2026) and CBUAE Model Management Standards; CBUAE-led guidelines for financial institutions adopting enabling technologies; DIFC Data Protection Law and Regulation 10 (autonomous and semi-autonomous systems; certification approach); ADGM data protection regulations (no AI-specific rule); DFSA and FSRA supervisory expectations; sovereign AI and data-residency emphasis.
- Resources: [CBUAE guidance note press release](https://www.centralbank.ae/en/news-and-publications/news-and-insights/press-release/cbuae-issues-guidance-note-to-protect-consumers-and-ensure-responsible-use-of-artificial-intelligence-in-the-financial-sector/) (bot-blocked); [CMS, Navigating AI in the UAE: a financial services perspective](https://cms.law/en/are/legal-updates/navigating-ai-in-the-uae-a-financial-services-perspective); [Mayer Brown on DIFC Regulation 10](https://www.mayerbrown.com/en/insights/publications/2026/01/ai-regulation-in-the-difc-personal-data-processed-through-autonomous-and-semi-autonomous-systems)

**16.8 Other jurisdictions and international bodies**
- Why: global banks apply the strictest applicable rule; interviewers may probe awareness.
- Depth: Awareness.
- Subtopics: United States (sector regulators, state laws, no federal AI act); United Kingdom (principles-based, PRA SS1/23 on model risk); China (generative AI measures, labelling rules); Hong Kong (HKMA guidance on GenAI); international bodies (FSB, BIS, IOSCO, FATF, OECD AI Principles); G7 / Hiroshima process.
- Resources: [FSB, Financial stability implications of AI](https://www.fsb.org/2024/11/the-financial-stability-implications-of-artificial-intelligence/); [BIS Annual Economic Report 2024, chapter on AI](https://www.bis.org/publ/arpdf/ar2024e3.htm); [Bank of England SS1/23](https://www.bankofengland.co.uk/prudential-regulation/publication/2023/may/model-risk-management-principles-for-banks-ss)

**16.9 Intellectual property and copyright**
- Why: affects training data, output ownership and vendor contracts.
- Depth: Awareness.
- Subtopics: copyright in training data and ongoing litigation; fair use / text-and-data-mining exceptions by jurisdiction; copyrightability of AI-generated output and the human-authorship requirement; output infringement risk; vendor indemnities; open-source and open-weight model licences; trade secrets and confidential data in prompts; licensing deals for content.
- Resources: [US Copyright Office: Copyright and AI](https://www.copyright.gov/ai/)

**16.10 Contracts, liability and vendor terms**
- Why: PMs negotiate or review AI vendor terms with legal and procurement.
- Depth: Awareness.
- Subtopics: data-use and training clauses; retention and deletion; service levels for AI services; model-change notice; indemnities; liability for agent actions; audit rights; exit and portability; sub-processor chains.
- Resources: [NIST AI RMF](https://www.nist.gov/itl/ai-risk-management-framework); [MAS Project MindForge](https://www.mas.gov.sg/schemes-and-initiatives/project-mindforge)

### Inferences
- A learner using any course or article written before mid-2026 will carry at least three stale facts: the EU high-risk date, SR 11-7 as the live US standard, and MAS guidelines as a consultation draft. The syllabus should flag these explicitly.
- For a Singapore or Dubai banking role, the minimum reading list is: MAS Guidelines on AI Risk Management, the MindForge Operationalisation Handbook, IMDA's agentic framework, the CBUAE Guidance Note, and the OWASP agentic Top 10. These are free and short relative to their interview value.
- The frameworks converge on the same control set (inventory, risk tiering, human oversight, testing, monitoring, third-party management, board accountability), so learning one deeply (MAS / MindForge) makes the others quick.

### Gaps
- Regulation number of the Digital Omnibus on AI: Orrick's article links to EUR-Lex for "Regulation (EU) 2026/1744", but the number is inferred from a link address and I could not open EUR-Lex (it returned HTTP 202 to an automated client). Treat the number as unconfirmed.
- Adoption dates for the Omnibus differ between secondary sources (Council approval reported as 29 June 2026; adoption by co-legislators reported as 1 July and 8 July 2026). Only the Commission's "entered into force on 27 July 2026" is from a primary page.
- Sources differ on whether Article 50(2) marking obligations moved to 2 December 2026 for all systems or only for generative systems already on the market before August 2026; Orrick states the latter. Any changes to the Article 4 AI literacy obligation were not confirmed.
- I did not read the MAS Guidelines PDF itself; the content summary relies on the MAS landing page and law-firm notes. The guidelines' detailed section structure is therefore not reproduced.
- IMDA's four dimension names are paraphrased from secondary summaries; the search summary listed them slightly differently (risk bounding, responsibility allocation, human oversight, technical controls). Check the PDF for exact wording.
- RBI FREE-AI is a committee report. I did not establish whether RBI has since issued binding directions implementing it. The remaining 23 recommendations were not read because the page was truncated.
- DPDP phase dates vary by a day between sources (12, 13 or 14 November 2026; 12 or 13 May 2027). Confirm against the gazette notification.
- CBUAE Guidance Note: the primary press-release page blocked automated access, so details come from law-firm and press summaries. The exact publication date (11 vs 23 February 2026) is unresolved. Whether DIFC published its 2026 certification requirements was not confirmed.
- The ordered list of the OWASP LLM Top 10 2026 edition was not retrieved (the page does not render the list as text). From background knowledge, the 2025 edition categories were: Prompt Injection; Sensitive Information Disclosure; Supply Chain; Data and Model Poisoning; Improper Output Handling; Excessive Agency; System Prompt Leakage; Vector and Embedding Weaknesses; Misinformation; Unbounded Consumption. The 2026 order and any category changes should be read from the OWASP page.
- Whether SR 26-2 places generative and agentic AI inside or outside its scope was not verified; I did not open the letter text.
- ISO/IEC 42001 details and the standards named in 16.2 are from background knowledge; the ISO page blocked automated access.

---

## Key question 8: Domain add-on for banking and payments

### Takeaway
The banking add-on has three parts: established predictive use cases (fraud, AML transaction monitoring, sanctions screening, credit) where classical metrics and explainability dominate; model risk management, whose US reference changed from SR 11-7 to SR 26-2 in April 2026; and agentic commerce, where several protocols (Visa TAP / Intelligent Commerce, Mastercard Agent Pay, Google AP2, OpenAI and Stripe ACP, Coinbase x402, Stripe and Tempo MPP) operate at different layers and are still settling.

### Cited Findings
- Visa introduced the Trusted Agent Protocol on 14 October 2025 as a framework for secure communication between AI agents and merchants; it is built on HTTP Message Signatures, and Visa said it was aligning with Coinbase on x402 interoperability (per search-result summary of Visa's press release) — [Visa Intelligent Commerce](https://corporate.visa.com/en/products/intelligent-commerce.html)
- In June 2026 Visa described Agent Scoring, an Agentic Registry of verified agents and merchants, a "Large Transaction Model", stablecoin settlement and token enhancements (per search-result summary of a Visa company-news page) — [Visa](https://corporate.visa.com/en/sites/visa-perspectives/company-news/visa-payments-forum-showcases-intelligent-programmable-commerce.html)
- Mastercard Agent Pay launched in April 2025 with Microsoft, IBM and Braintree as initial partners and issues agentic tokens on its existing tokenisation infrastructure; Citi and US Bank were the first issuers; Microsoft's Copilot Checkout, built on Agent Pay with PayPal, launched to consumers in January 2026 — [Digital Commerce 360](https://www.digitalcommerce360.com/2026/04/02/visa-mastercard-in-agentic-commerce/)
- ACP (OpenAI and Stripe) is a checkout layer between an AI surface and a merchant using fiat through existing processors; AP2 (Google, 60+ partners) centres on cryptographically signed mandates expressing user intent and is rail-agnostic; x402 (Coinbase) is an HTTP-native stablecoin settlement layer; MPP (Stripe and Tempo, launched March 2026) is similar to x402 but supports both traditional and crypto methods. Sources are vendor and developer blogs — [Fireblocks](https://www.fireblocks.com/blog/agentic-payment-protocols-compared); [Nordic APIs](https://nordicapis.com/a-guide-to-5-agent-payment-protocols/)
- Several of these sources argue the protocols sit at different layers and are complementary; Google included an A2A x402 extension in AP2 — [Fireblocks](https://www.fireblocks.com/blog/agentic-payment-protocols-compared)
- One developer-blog source reports that OpenAI scaled back in-chat purchasing in early March 2026 in favour of an app-based model (low-authority source, unconfirmed) — [DEV Community](https://dev.to/ai-agent-economy/x402-vs-acp-vs-ucp-which-agent-payment-protocol-should-you-actually-use-in-2026-2ecp)
- SR 26-2 / OCC Bulletin 2026-13 (17 April 2026) supersede SR 11-7 and also rescind the 2021 interagency statement on model risk management for BSA/AML systems — [Federal Reserve SR 26-2](https://www.federalreserve.gov/supervisionreg/srletters/sr2602.htm); [OCC Bulletin 2026-13](https://www.occ.gov/news-issuances/bulletins/2026/bulletin-2026-13.html)
- RBI's FREE-AI summary coverage says recommendations include explainability and bias checks for credit and underwriting models and extending model risk management and audit to AI (secondary summary) — [Chambers](https://chambers.com/articles/rbi-committee-report-on-responsible-ai-in-the-financial-sector-free-ai-framework)
- The Wolfsberg Group has published principles for using AI and ML in financial crime compliance — [Wolfsberg Group](https://www.wolfsberg-group.org/news/wolfsberg-principles-for-using-artificial-intelligence-and-machine-learning-in-financial-crime-compliance)

### Taxonomy

#### D17. Banking and payments AI (about 16 hours)

**17.1 AI use-case map for banking and payments**
- Why: lets the learner place any interview case in a known category.
- Depth: Working knowledge.
- Subtopics: by function — fraud and scams; AML / CFT; sanctions and name screening; KYC / onboarding and document processing; credit scoring and underwriting; collections; customer service assistants; relationship-manager copilots; operations (payment repair, exceptions and investigations, reconciliation, ISO 20022 message enrichment); compliance (regulatory change, policy Q&A, surveillance, complaint handling); software engineering; treasury and liquidity forecasting. By technology — predictive ML vs GenAI vs agentic.
- Resources: [BIS Annual Economic Report 2024, chapter on AI](https://www.bis.org/publ/arpdf/ar2024e3.htm); [FSB, Financial stability implications of AI](https://www.fsb.org/2024/11/the-financial-stability-implications-of-artificial-intelligence/)

**17.2 Fraud and scam detection in payments**
- Why: the largest production AI use case in payments; real-time constraints match the learner's background.
- Depth: Working knowledge.
- Subtopics: rules vs ML scoring vs hybrid; supervised models on labelled fraud; anomaly detection; graph and network analytics for mule accounts; behavioural biometrics and device signals; real-time scoring latency budgets in instant payments; authorised push payment scams and confirmation-of-payee style controls; metrics (detection rate, false positive rate, value detection rate, alert-to-fraud ratio, customer friction); feedback and label delay (chargebacks, disputes); model drift and adversarial adaptation; consortium and network-level models; GenAI-enabled fraud (deepfakes, synthetic identity).
- Resources: [BIS Annual Economic Report 2024, chapter on AI](https://www.bis.org/publ/arpdf/ar2024e3.htm); [Google ML Crash Course: classification](https://developers.google.com/machine-learning/crash-course)

**17.3 AML transaction monitoring**
- Why: high false-positive rates make it a prime AI target with heavy regulatory scrutiny.
- Depth: Working knowledge.
- Subtopics: scenario / rules-based monitoring and threshold tuning; ML alert scoring and prioritisation; segmentation; unsupervised detection of unknown typologies; network analysis; alert triage and auto-closure (and regulator expectations); GenAI for investigation summaries and SAR / STR narrative drafting; agentic investigation assistants with human decision; below-the-line testing; model validation of monitoring systems; explainability of alerts; audit trail.
- Resources: [Wolfsberg principles for AI and ML in financial crime compliance](https://www.wolfsberg-group.org/news/wolfsberg-principles-for-using-artificial-intelligence-and-machine-learning-in-financial-crime-compliance); [FATF, Opportunities and challenges of new technologies for AML/CFT](https://www.fatf-gafi.org/en/publications/Digitaltransformation/Opportunities-challenges-new-technologies-for-aml-cft.html) (bot-blocked)

**17.4 Sanctions and name screening**
- Why: zero-tolerance domain where AI is used mainly to reduce false positives.
- Depth: Working knowledge.
- Subtopics: name and payment screening; fuzzy matching and transliteration; ML and LLM-assisted alert discounting; entity resolution; adverse-media screening with NLP; real-time screening in instant payments; no-false-negative constraint; explainability and evidence for each discounted alert; list-update latency; regulator expectations on model use in screening.
- Resources: [Wolfsberg principles for AI and ML in financial crime compliance](https://www.wolfsberg-group.org/news/wolfsberg-principles-for-using-artificial-intelligence-and-machine-learning-in-financial-crime-compliance); [OFAC](https://www.treasury.gov/ofac)

**17.5 Model risk management in banks**
- Why: every bank AI product passes through MRM; a PM who can speak this language is rare.
- Depth: Working knowledge.
- Subtopics: definition of a model and model risk; model inventory and tiering; development, implementation and use standards; independent validation and effective challenge; conceptual soundness, outcomes analysis, benchmarking, ongoing monitoring; documentation; vendor / third-party models; governance and three lines of defence; SR 11-7 concepts and its April 2026 replacement SR 26-2 / OCC Bulletin 2026-13; PRA SS1/23; MAS AI model risk information paper and AI Risk Management Guidelines; CBUAE Model Management Standards; applying MRM to GenAI and agents (non-determinism, validating vendor foundation models you cannot inspect, prompt and configuration as model components, eval evidence as validation evidence, change control on model upgrades). [OUTDATED]: citing SR 11-7 as the current US standard; it is still essential conceptual background and "SR 11-7 style" remains common shorthand.
- Resources: [Federal Reserve SR 26-2](https://www.federalreserve.gov/supervisionreg/srletters/sr2602.htm); [Bank of England SS1/23](https://www.bankofengland.co.uk/prudential-regulation/publication/2023/may/model-risk-management-principles-for-banks-ss); [MAS information paper on AI model risk management](https://www.mas.gov.sg/publications/monographs-or-information-paper/2024/artificial-intelligence-model-risk-management)

**17.6 Explainability for credit and compliance decisions**
- Why: legal duties to give reasons and to avoid discrimination constrain model choice.
- Depth: Working knowledge.
- Subtopics: adverse action / reason-code requirements; why "the model is complex" is not a defence; inherently interpretable models vs post-hoc methods for credit; fair lending and disparate impact testing; less-discriminatory-alternative search; alternative data risks; EU AI Act high-risk classification of creditworthiness assessment; explainability to customers vs validators vs regulators; limits on using LLMs as decision-makers vs as assistants; record-keeping for decisions.
- Resources: [CFPB Circular 2022-03 on adverse action and complex algorithms](https://www.consumerfinance.gov/compliance/circulars/circular-2022-03-adverse-action-notification-requirements-in-connection-with-credit-decisions-based-on-complex-algorithms/); [Interpretable Machine Learning](https://christophm.github.io/interpretable-ml-book/); [MAS Veritas](https://www.mas.gov.sg/schemes-and-initiatives/veritas)

**17.7 Agentic commerce and agentic payments**
- Why: the fastest-moving payments topic of 2025 to 2026 and directly relevant to Visa, Mastercard, Stripe and bank issuer roles.
- Depth: Working knowledge (explain the trust problem and compare the protocols).
- Subtopics:
  - Concepts: agent-initiated vs human-present transactions; the trust problem (is this agent authorised, by whom, for what, up to how much); intent and mandates; agent identity and verification ("know your agent"); delegated authentication; tokenisation for agents and scoped credentials; merchant bot management vs trusted agents; discovery and checkout; disputes, liability and chargebacks when an agent errs; consumer protection and consent; fraud models for agent traffic.
  - Protocols and programmes: Visa Intelligent Commerce and Trusted Agent Protocol; Mastercard Agent Pay and agentic tokens; Google Agent Payments Protocol (AP2) with signed mandates; OpenAI and Stripe Agentic Commerce Protocol (ACP) and shared payment tokens; Coinbase x402 (HTTP 402, stablecoin micropayments); Stripe and Tempo Machine Payments Protocol (MPP); Universal Commerce Protocol (UCP); how MCP and A2A sit underneath.
  - Layer view: discovery / catalogue, checkout, authorisation and intent, credential / token, settlement rail.
  - Issuer, acquirer and scheme implications; real-time payments and account-to-account agent payments; stablecoin settlement; regulatory open questions.
- Resources: [AP2 protocol site](https://ap2-protocol.org/); [Agentic Commerce Protocol site](https://www.agenticcommerce.dev/); [x402 site](https://www.x402.org/); also [Visa Intelligent Commerce](https://www.visa.com/en-us/solutions/intelligent-commerce), [Mastercard Agent Pay developer page](https://developer.mastercard.com/product/mastercard-agent-pay/), [Stripe agentic commerce docs](https://docs.stripe.com/agentic-commerce), [Google Cloud AP2 announcement](https://cloud.google.com/blog/products/ai-machine-learning/announcing-agents-to-payments-ap2-protocol), [MPP site](https://mpp.dev/), [UCP site](https://ucp.dev/)

**17.8 GenAI and agents in bank operations and compliance**
- Why: most near-term bank GenAI products are internal copilots under human control.
- Depth: Working knowledge.
- Subtopics: policy and procedure Q&A with citations; regulatory change management and obligation mapping; payment investigations and exception handling; customer-service assistants and containment vs escalation; KYC file review; complaint classification; code modernisation; controls for customer-facing use (disclosure, advice boundaries, record-keeping); conduct risk; operational resilience and outsourcing rules for model providers; concentration risk on a few AI vendors.
- Resources: [MAS Project MindForge](https://www.mas.gov.sg/schemes-and-initiatives/project-mindforge); [BIS FSI Insights No 63](https://www.bis.org/fsi/publ/insights63.htm)

**17.9 Financial-sector supervisory expectations (cross-reference to D16)**
- Why: consolidates what a bank PM must evidence before launch.
- Depth: Working knowledge.
- Subtopics: MAS Guidelines and MindForge; CBUAE Guidance Note; RBI FREE-AI; HKMA guidance; EU AI Act for financial use cases; common evidence pack (use-case risk assessment, inventory entry, validation / eval report, fairness test, human-oversight design, monitoring plan, third-party assessment, customer disclosure).
- Resources: [MAS Guidelines on AI Risk Management](https://www.mas.gov.sg/regulation/guidelines/guidelines-on-artificial-intelligence-risk-management-for-financial-institutions); [RBI FREE-AI report](https://rbi.org.in/Scripts/PublicationReportDetails.aspx?ID=1306); [Pinsent Masons on the CBUAE guidance](https://www.pinsentmasons.com/out-law/news/uae-central-bank-responsible-ai-guidance-financial-sector)

### Inferences
- The protocols are best taught as a layered comparison rather than a race: card-network programmes handle agent identity and tokenised credentials on card rails, AP2 handles proof of user intent, ACP handles merchant checkout from an AI surface, and x402 / MPP handle machine-to-machine settlement. This framing is supported by the comparison sources but those sources are vendors with an interest.
- This learner's real-time payments and compliance background maps almost one-to-one onto 17.2 to 17.5 and 17.7; a portfolio project in this domain (for example an agentic payment-investigation assistant with an eval suite and an MRM-style evidence pack) would differentiate strongly from generic course capstones.
- "SR 11-7 style" remains the working shorthand in job descriptions and vendor material, so the learner should know both the 2011 concepts and the 2026 replacement.

### Gaps
- Agentic-payments facts rest largely on vendor blogs, trade press and search summaries. I did not open the protocol specifications, so technical details (mandate types, token formats) are not stated.
- No consolidated primary source was found for current issuer and market availability of Visa Intelligent Commerce or Mastercard Agent Pay, including availability in Singapore, India or the UAE.
- The report that OpenAI scaled back in-chat purchasing in March 2026 comes from a single developer blog and is unconfirmed.
- UCP's ownership and status were not verified in this session; it is listed because it appears in comparison articles and the site is live.
- The FATF and Wolfsberg documents listed were not read in this session; they are included as recognised references. No regulator-published quantitative benchmark for AI in transaction monitoring was collected.
- No source was found describing how Asian or Gulf regulators specifically treat agent-initiated payments.

---

## Key question 9: Career — role archetypes, interview formats, portfolio projects, Singapore and Dubai hiring expectations

### Takeaway
2026 postings and interview guides ask for technical fluency with LLM applications (retrieval, agents, evaluation), hands-on prototyping, eval design, and in regulated settings, governance and audit awareness. Evidence specific to Singapore banks and Dubai employers is thin; the Singapore postings found were mostly technology and crypto firms, and no Dubai bank AI PM posting was retrieved.

### Cited Findings
- A Singapore enterprise-AI posting asks for comfort with APIs, data flows and the basics of LLM applications including retrieval, agents and evaluation (per search-result summary) — [JobStreet Singapore](https://sg.jobstreet.com/job/95689494)
- A Randstad Singapore AI PM role expects prototyping with tools like Claude Code or Codex and trading off RAG, fine-tuning, tool calling and cost (per search-result summary) — [Randstad Singapore](https://www.randstad.com.sg/jobs/ai-product-manager_singapore_47037908/)
- OKX roles (Singapore-listed) focus on evals and agent quality: owning QA and evals for multilingual AI agents, and hands-on work with agent harnesses and evals on subjective quality problems (per search-result summary) — [OKX posting](https://jobs.theblockchainassociation.org/companies/okx/jobs/88280532-senior-product-manager-multilingual-ai-and-evals); [OKX posting](https://jobs.theblockchainassociation.org/companies/okx/jobs/75961257-senior-product-manager-conversational-ai-chatbot-agent-quality)
- AI71 (Abu Dhabi-based) describes selling into ministries and banks and wants a PM who understands how AI products fail: hallucination, drift, latency, cost, prompt injection (per search-result summary) — [AI71 posting](https://job-boards.eu.greenhouse.io/ai71/jobs/4933311101)
- A Selby Jennings UAE listing for a Technical AI Product Manager exists (content not retrieved) — [Selby Jennings](https://www.selbyjennings.com/en-ae/job/technical-ai-product-manager-pr612064_1792395882)
- Interview loops combine traditional PM rounds (product sense, execution, strategy) with AI-specific rounds (technical fluency, eval design, trust and safety); estimation questions have largely faded (prep-site reporting) — [Exponent](https://www.tryexponent.com/blog/ai-product-manager-interview-questions); [KORE1](https://www.kore1.com/ai-product-manager-interview-questions-2026/)
- Some loops include live AI prototyping or "vibe-coding" rounds and agent architecture questions; Meta is reported to run a "Product Sense with AI" format where candidates use AI during the interview (prep-site and candidate reports, not company disclosures) — [Product School](https://productschool.com/blog/ai-for-product-managers/ai-product-sense); [KORE1](https://www.kore1.com/ai-product-manager-interview-questions-2026/)
- A recruiting-firm article describes an "Agent PM" role that owns the end-to-end lifecycle of enterprise AI agents, with a typical bar of 5 to 7+ years building highly technical products — [Paraform](https://www.paraform.com/insights/what-is-agent-pm-role-startups-hiring)
- Capstone norms: Product School requires six artifacts in a repository; AI Product Academy requires building, evaluating and launching a product with a demo day — [Product School](https://productschool.com/certifications/ai-product-management); [Maven](https://maven.com/marily-nika/ai-pm-bootcamp)

### Taxonomy

#### D18. Career, interviews and portfolio (about 10 hours plus a 20-hour capstone)

**18.1 AI PM role archetypes**
- Why: target the right roles and tailor the narrative.
- Depth: Working knowledge.
- Subtopics: AI-native product PM (the product is the AI; chat assistants, agents); AI-enabled feature PM (adds AI to an existing product; the most common role in banks); AI platform / infrastructure PM (internal model gateways, eval platforms, agent platforms, developer tools); applied AI / ML PM (predictive models such as fraud, credit, recommendations; closest to data science); model / research PM at labs; Agent PM; forward-deployed / solutions PM; AI governance or responsible-AI product roles; adjacent titles (AI product owner, AI business analyst, AI transformation lead).
- Resources: [Paraform, What is an Agent PM](https://www.paraform.com/insights/what-is-agent-pm-role-startups-hiring); [SVPG on AI product management](https://www.svpg.com/ai-product-management/)

**18.2 Skills matrix and gap analysis**
- Why: converts the taxonomy into a personal plan.
- Depth: Hands-on.
- Subtopics: core PM craft; AI technical fluency; evals; prototyping; AI economics; risk and governance; domain depth; self-assessment by domain; choosing a "spike" (for this learner: regulated financial services plus agents plus evals).
- Resources: [Exponent, AI PM interview questions](https://www.tryexponent.com/blog/ai-product-manager-interview-questions); [Product School, AI product sense](https://productschool.com/blog/ai-for-product-managers/ai-product-sense)

**18.3 Interview formats and question types**
- Why: preparation should mirror the loop.
- Depth: Hands-on (practise aloud).
- Subtopics: AI product sense / design ("design an AI assistant for X"); AI technical fluency ("explain RAG vs fine-tuning", "how do agents use tools", "what is MCP"); eval design ("how would you evaluate this feature"); metrics and success measurement; agent system design (tools, memory, orchestration, guardrails, human oversight, fallbacks); AI strategy ("build vs buy", "what is the moat"); trust, safety and ethics cases; execution and trade-offs (quality vs latency vs cost); live prototyping round; take-home (PRD plus eval plan); behavioural and cross-functional leadership; debugging a failing AI feature; "tell me about an AI product you admire and how you would improve it".
- Resources: [Exponent, AI PM interview questions](https://www.tryexponent.com/blog/ai-product-manager-interview-questions); [IGotAnOffer, AI PM interview guide](https://igotanoffer.com/en/advice/ai-product-manager-interview) (bot-blocked); [KORE1, AI PM interview questions 2026](https://www.kore1.com/ai-product-manager-interview-questions-2026/)

**18.4 Portfolio projects**
- Why: hiring managers ask for evidence of shipped or built AI work.
- Depth: Hands-on.
- Subtopics: what a credible portfolio contains (working prototype, AI PRD, eval set and results, failure taxonomy, cost model, risk assessment, demo video, write-up); public artefacts (repository, case-study post); project ideas for this learner — payment-investigation agent with tools and approval gates; AML alert-narrative assistant with an eval suite; policy / regulation Q&A with citations and groundedness evals; sanctions-alert discounting assistant with explainability pack; agentic-commerce demo using a public protocol sandbox; MRM-style validation pack for an LLM feature.
- Resources: [Kaggle 5-day AI Agents course (has a capstone)](https://www.kaggle.com/learn-guide/5-day-agents); [Hugging Face Agents Course](https://huggingface.co/learn/agents-course)

**18.5 Regional job-market expectations (Singapore, UAE, India)**
- Why: tailor the application to local regulators and employers.
- Depth: Awareness.
- Subtopics: Singapore — MAS Guidelines, MindForge, IMDA frameworks as talking points; employers across banks, super-apps, card networks, crypto exchanges and model labs' regional offices. UAE — CBUAE guidance, DIFC Regulation 10, sovereign AI and Arabic-language capability; employers across banks, government-linked AI firms and super-apps. India — RBI FREE-AI, DPDP, UPI-scale payments; fintech and global capability centres. Common asks: LLM application basics, agents, evals, prototyping, governance and audit readiness.
- Resources: [MAS Guidelines on AI Risk Management](https://www.mas.gov.sg/regulation/guidelines/guidelines-on-artificial-intelligence-risk-management-for-financial-institutions); [CMS, Navigating AI in the UAE](https://cms.law/en/are/legal-updates/navigating-ai-in-the-uae-a-financial-services-perspective)

**18.6 Staying current**
- Why: the half-life of AI product knowledge is short.
- Depth: Hands-on (set up a routine).
- Subtopics: primary sources (lab engineering blogs, release notes, regulator pages); practitioner newsletters; annual reports; a monthly re-test of your own eval set on new models; filtering hype.
- Resources: [Anthropic engineering blog](https://www.anthropic.com/engineering); [OpenAI business guides](https://openai.com/business/guides-and-resources/); [Aakash Gupta, Product Growth](https://www.news.aakashg.com/); also [Simon Willison's blog](https://simonwillison.net/series/prompt-injection/), [Product Compass](https://www.productcompass.pm/)

### Inferences
- The four requested archetypes (AI-native, AI platform, AI-enabled feature, applied AI / ML) are a practitioner convention; I found no single authoritative source defining them. For a banking Lead BA / PO, the AI-enabled feature PM and applied AI / ML PM roles in financial institutions, and platform or agentic-payments roles at networks, are the most direct entries.
- Because Dubai and Singapore bank postings were not retrieved, the safest reading is that those employers will ask for the same technical core seen in technology-firm postings plus stronger governance evidence, which the MAS and CBUAE documents make explicit expectations of the institution.
- Certificates appear to matter less than artefacts: the leading courses themselves grade on built artifacts and demo days.

### Gaps
- No AI PM job descriptions were retrieved from OpenAI, Anthropic, Google, Microsoft, Stripe, Visa, Mastercard, DBS, Grab, Emirates NBD or Careem. Their careers pages should be checked directly.
- No verified description of OpenAI or Anthropic PM interview loops was found; available material is prep-site and candidate reporting.
- No salary or demand statistics for Singapore or Dubai AI PM roles were collected.
- The job-posting details cited are from search-result summaries of the postings, not from full reads; postings also expire, so links may stop working.

---

## Key question 10: Recommended self-study sequence (30 to 45 minutes per day) and hours per domain

### Takeaway
The full syllabus is about 240 hours including a capstone, which is roughly 12 months at 35 to 40 minutes a day; an interview-ready core of about 120 hours can be completed in about 6 months by taking the "core" portion of each phase. The sequence front-loads LLM fundamentals and hands-on prototyping, puts evals in the middle as the anchor skill, and uses the learner's banking strengths late for differentiation.

### Cited Findings
- Reference workloads from paid courses: Product School AIPC is 12 live hours plus 12 labs over 3 weeks; Product Faculty estimates 4 to 6 hours per week over about 5 weeks; AI Product Academy estimates 4 to 6 hours per week with 76 lessons; Duke's specialization is 51 hours — [Product School](https://productschool.com/certifications/ai-product-management); [Maven, Product Faculty](https://maven.com/product-faculty/ai-product-management-certification); [Maven, AI Product Academy](https://maven.com/marily-nika/ai-pm-bootcamp); [Coursera, Duke](https://www.coursera.org/specializations/ai-product-management-duke)
- All three cohort courses end in a built capstone with multiple artifacts, which supports allocating a dedicated capstone block — [Product School](https://productschool.com/certifications/ai-product-management); [Maven, AI Product Academy](https://maven.com/marily-nika/ai-pm-bootcamp)

### Inferences

**Hours per domain (my estimate; no external benchmark exists for self-study hours)**

| Domain | Full hours | Core hours | Main depth |
|---|---|---|---|
| D1 ML foundations | 8 | 5 | Awareness / working |
| D2 LLM and GenAI fundamentals | 14 | 10 | Working |
| D3 Model landscape and selection | 6 | 3 | Working |
| D4 Lifecycle, opportunity, discovery | 10 | 6 | Working / hands-on |
| D5 Data strategy | 6 | 3 | Working |
| D6 Specs, prompt and context engineering | 14 | 9 | Hands-on |
| D7 RAG | 10 | 6 | Working |
| D8 Agents | 20 | 12 | Working / hands-on |
| D9 Prototyping and AI-native workflow | 16 | 10 | Hands-on |
| D10 LLMOps and production | 8 | 3 | Awareness / working |
| D11 Evals | 22 | 14 | Hands-on |
| D12 Observability, experimentation, metrics | 10 | 5 | Working |
| D13 Business and strategy | 14 | 7 | Working / hands-on |
| D14 AI UX | 10 | 5 | Working |
| D15 Responsible AI, safety, security | 12 | 6 | Working |
| D16 Governance, regulation, IP | 14 | 6 | Working |
| D17 Banking and payments | 16 | 8 | Working |
| D18 Career and interviews | 10 | 6 | Hands-on |
| Capstone | 20 | 10 | Hands-on |
| Total | 240 | 134 | |

At 35 to 40 minutes a day, seven days a week, a learner covers about 4 to 4.5 hours per week. The full path is therefore about 53 to 60 weeks; the core path about 30 to 33 weeks.

**Phased sequence (weeks assume about 4.5 hours per week on the full path)**

| Phase | Weeks | Domains | Daily micro-learning pattern | Output |
|---|---|---|---|---|
| 0. Orientation | 1 | D18.1, D18.2 | Read role archetypes; self-assess against the 18 domains | Personal gap map |
| 1. Foundations | 2 to 7 | D1, D2, D3 | One concept per day: 20 min video or reading, 10 min note in own words, 5 min try it in a chat tool or tokenizer | One-page explainers: tokens, context window, RAG vs fine-tune; a model comparison table |
| 2. Hands-on building I | 8 to 14 | D6, D9 | Alternate days: read a guide (docs), then build for 30 min | A prompt / skill file; one clickable prototype; first AI PRD draft |
| 3. Knowledge and agents | 15 to 21 | D7, D8 | Read one pattern, then sketch or build it in a no-code or coding-agent tool | A RAG demo over a public regulation; a tool-using agent with an approval gate; an autonomy and control spec |
| 4. Quality (anchor phase) | 22 to 29 | D11, D12 | 15 traces reviewed per day for a week; then build golden set; then one judge | Failure taxonomy from 100 traces; golden set of 50 to 100 cases; one validated LLM judge; metrics plan |
| 5. Product, UX and business | 30 to 37 | D4, D5, D14, D13 | Read one framework, apply it to the running project | Use-case scoring sheet; failure-state map; token cost model; pricing and moat memo |
| 6. Risk and governance | 38 to 43 | D15, D16 | One primary document per week, 30 min per day, with a one-page summary | OWASP-based threat model; a regulatory crib sheet with dates (EU, Singapore, India, UAE, US) |
| 7. Banking and payments | 44 to 47 | D17 | One use case or protocol per session | Agentic-payments protocol comparison; MRM-style evidence pack outline |
| 8. Production awareness | 48 to 49 | D10 | Reading only | Release and model-change checklist |
| 9. Capstone and interviews | 50 to 56 | Capstone, D18.3 to D18.6 | Build on weekdays; one mock question aloud per day in the final weeks | Public portfolio: prototype, PRD, evals, cost model, risk pack; interview answer bank |

**Core (6-month) variant.** Keep phases 0 to 4 in full except D3 and D10 at reading level only; compress phase 5 to D4 and D13.1 to D13.4; in phase 6 read only the MAS Guidelines page and MindForge handbook, the EU AI Act timeline, and the OWASP agentic Top 10; in phase 7 cover 17.5 and 17.7 only; shorten the capstone to one project with an eval suite.

**Micro-learning rules that fit 30 to 45 minutes**
- One topic per session; end each session by writing three sentences from memory.
- At least two of every five sessions should be hands-on from phase 2 onward.
- Keep one running project through phases 2 to 9 so each new topic is applied to the same artefact.
- Revisit dated facts (regulatory dates, model prices, protocol status) just before interviews, because they change.
- Suggested free spine in order: Generative AI for Everyone; Karpathy's LLM talks; Anthropic and OpenAI prompt guides; Anthropic's "Building effective agents" and "Effective context engineering"; Hamel Husain's evals posts; PAIR Guidebook; NIST AI RMF and AI 600-1; MAS and IMDA documents; OWASP lists.

**Paid options if a cohort is wanted (prices as listed on 8 Dec 2026).** Product School AIPC ($2,999, 3 weeks) is the most compact artefact-driven option; AI Product Academy ($2,500) has the broadest session list; Product Faculty ($5,000 bundle) is the longest programme. None covers D15 to D17 in depth, so self-study of those domains is needed either way.

### Gaps
- Hour estimates are my judgement; I found no published benchmark for self-study time per AI PM topic.
- I did not test the learning resources for length, so individual session fits within 30 to 45 minutes are assumed; long items (Karpathy talks, NIST documents, the MindForge handbook) need splitting across days.
- Several recommended newsletters (Lenny's Newsletter, Aakash Gupta) are partly paywalled; I did not check which specific posts are free.
- Resource availability was checked by HTTP status only; I did not confirm that every page's content is unchanged from when it was written, and links to job postings and course cohorts will go stale.
