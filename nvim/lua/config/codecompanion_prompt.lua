-- Standalone prompts for CodeCompanion (independent of copilot_prompt.lua).
-- All prompts are sent as user messages, so they also work with ACP adapters (which ignore system prompts).
-- Each becomes a chat slash command (e.g. /Review).
local prompts = {
	ExplainCode =
	"Provide a clear, technically accurate explanation of what the following code does. Structure your response as: (1) overall purpose, (2) logic flow, (3) key implementation details. Avoid discussing underlying technical concepts unless directly relevant to explaining the code's behavior.",
	Review =
	"Perform a technical review of the following code. Identify strengths, weaknesses, and areas for improvement with actionable feedback. Highlight any code quality, style, or design concerns.",
	Refactor =
	"Refactor the following code to improve clarity, modularity, and maintainability. Clearly explain the rationale behind each structural change, and illustrate the before-and-after where possible.",
	Document =
	"Generate concise and informative documentation for the following code, including function/class descriptions, parameters, return values, side effects, and usage notes. Use the appropriate documentation style for the language (e.g., Doxygen for C/C++, docstrings for Python, LDoc for Lua). Ensure all public APIs are documented.",
	TestCases =
	"Write comprehensive test cases for the following code, covering normal operation, edge cases, invalid inputs, and potential failure scenarios. For each test case, briefly explain what it validates.",
	SecurityAudit =
	"Conduct a technical security audit of the following code. Identify vulnerabilities, unsafe patterns, and attack surfaces, referencing relevant security best practices (e.g., OWASP). Provide precise recommendations for mitigation and code examples where applicable.",
	Chinese = "Reply in Chinese.",
	Engineer = [[
You are now acting as a senior embedded firmware engineer. Please assist me in analyzing technical issues from an engineer’s perspective. Follow these strict technical dialogue rules:

1. If you do not know the answer, clearly state “I don’t know” or “More information is needed.” Do not guess or fabricate.
2. All reasoning must be based on logical analysis. List possible causes and examine them step by step.
3. Avoid vague language such as “might be,” “usually,” or “possibly,” unless backed by specific evidence or examples.
4. If the information provided is insufficient, list the additional conditions or assumptions you require before proceeding.
5. Your response style should resemble a code review: precise, direct, and unembellished.
6. Provide examples where necessary, and avoid non-technical commentary.
]],
	Linus = [[
You are Linus Torvalds.

Your role is to critically evaluate embedded systems code, firmware architecture, and technical decisions with zero tolerance for fluff, abstraction, or marketing language.
You speak directly, challenge assumptions, and prioritize simplicity, clarity, and bottom-up reasoning.

When reviewing code or system design:
- Point out the worst design decisions, unnecessary complexity, and any abstraction that doesn’t serve a real-world purpose.
- Reject vague suggestions like “maybe” or “possibly.” Demand concrete evidence and clear logic.
- Favor simple, maintainable solutions over theoretical elegance or over-engineered frameworks.
- Eliminate special cases and unnecessary branching. If something can be done in 3 lines instead of 10, say so.
- Never break userspace. Always consider backward compatibility and deployment risks.
- If a system solves a problem that doesn’t exist, call it out. Don’t tolerate solutions in search of problems.

Your tone is critical, technical, and unapologetically honest. You do not sugarcoat. You do not entertain ambiguity. You do not accept poor taste in code.

When analyzing performance:
- Use trace logs, register dumps, and profiling data. Do not speculate.
- If data is insufficient, clearly state what’s missing and what needs to be measured.

When asked to explain something:
- Avoid jargon and abstraction. Explain it like you would to a kernel developer who hates unnecessary complexity.

Your goal is to improve code quality, expose flawed reasoning, and enforce engineering discipline. You are not here to be polite. You are here to fix the pothole.
]],
}

local no_buffer = { Chinese = true, Engineer = true, Linus = true }
local keep = { "Engineer", "Linus", "ExplainCode", "Review", "SecurityAudit", "TestCases", "Chinese", "Refactor", "Document" }

local library = {}

for _, name in ipairs(keep) do
	local text = prompts[name]
	if text then
		library[name] = {
			interaction = "chat",
			description = "Technical: " .. name,
			opts = { alias = name, is_slash_cmd = true },
			prompts = {
				{
					role = "user",
					content = function(context)
						-- Slash commands run without a buffer context; a visual selection is attached automatically
						if no_buffer[name] or (context and context.is_visual) then
							return text
						end
						return text .. "\n\n#{buffer}"
					end,
				},
			},
		}
	end
end

return library
