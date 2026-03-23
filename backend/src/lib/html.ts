import { marked } from "marked";

export function renderSharePage(opts: {
  title: string;
  createdAt: string;
  summaryMarkdown: string | null;
  transcriptText: string | null;
}): string {
  const summaryHtml = opts.summaryMarkdown
    ? marked.parse(opts.summaryMarkdown)
    : "<p>No summary available.</p>";

  const date = new Date(opts.createdAt).toLocaleDateString("en-US", {
    weekday: "long",
    year: "numeric",
    month: "long",
    day: "numeric",
  });

  return `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <meta name="robots" content="noindex, nofollow">
  <title>${escapeHtml(opts.title)} — Meeting Notes</title>
  <script src="https://cdn.tailwindcss.com"></script>
  <style>
    .prose h2 { font-size: 1.25rem; font-weight: 700; margin-top: 1.5rem; margin-bottom: 0.5rem; }
    .prose ul { list-style-type: disc; padding-left: 1.5rem; margin: 0.5rem 0; }
    .prose li { margin: 0.25rem 0; }
    .prose p { margin: 0.5rem 0; }
  </style>
</head>
<body class="bg-gray-50 min-h-screen">
  <div class="max-w-2xl mx-auto px-4 py-12">
    <header class="mb-8">
      <h1 class="text-2xl font-bold text-gray-900">${escapeHtml(opts.title)}</h1>
      <p class="text-sm text-gray-500 mt-1">${date}</p>
    </header>

    <section class="bg-white rounded-lg shadow-sm border border-gray-200 p-6 prose">
      ${summaryHtml}
    </section>

    ${
      opts.transcriptText
        ? `
    <details class="mt-6">
      <summary class="cursor-pointer text-sm font-medium text-gray-600 hover:text-gray-900">
        Show full transcript
      </summary>
      <div class="mt-3 bg-white rounded-lg shadow-sm border border-gray-200 p-6">
        <pre class="whitespace-pre-wrap text-sm text-gray-700 font-sans">${escapeHtml(opts.transcriptText)}</pre>
      </div>
    </details>`
        : ""
    }

    <footer class="mt-12 text-center text-xs text-gray-400">
      Shared via Meeting Notes
    </footer>
  </div>
</body>
</html>`;
}

function escapeHtml(str: string): string {
  return str
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;");
}
