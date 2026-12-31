# Example

`main.blood` in the package root is the runnable example. It renders
a report card from a JSON spec, builds a small tree with the typed
helpers, and shows a hostile `javascript:` link being rejected:

```bash
cd examples && blood run
```

Output (line breaks added here for readability):

```html
<div class="genui genui-stack genui-gap-md">
  <h1 class="genui genui-heading">Weekly report</h1>
  <p class="genui genui-text">Revenue grew &lt;strong&gt;12%&lt;/strong&gt; &amp; costs fell.</p>
  <article class="genui genui-card genui-tone-success">
    <h3 class="genui-card-title">Highlights</h3>
    <ul class="genui genui-list">
      <li class="genui genui-list_item">1,240 new signups</li>
      <li class="genui genui-list_item">Churn down to 1.8%</li>
    </ul>
  </article>
  ...
</div>
rejected: root: 'href' is not an allowed URL
```

The spec behind the first block:

```json
{"component":"stack","props":{"gap":"md"},"children":[
  {"component":"heading","props":{"level":1,"text":"Weekly report"}},
  {"component":"text","text":"Revenue grew <strong>12%</strong> & costs fell."},
  {"component":"card","props":{"title":"Highlights","tone":"success"},"children":[
    {"component":"list","children":[
      {"component":"list_item","text":"1,240 new signups"},
      {"component":"list_item","text":"Churn down to 1.8%"}]}]},
  {"component":"progress","props":{"label":"Goal","value":72,"max":100}},
  {"component":"row","props":{"gap":"sm"},"children":[
    {"component":"button","props":{"label":"Export","action":"report.export","variant":"primary"}},
    {"component":"link","props":{"label":"Details","href":"https://example.com/report","external":true}}]}]}
```
