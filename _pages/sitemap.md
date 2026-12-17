---
layout: archive
title: "Sitemap"
permalink: /sitemap/
author_profile: true
---

{% include base_path %}

Browse the pages below or view the [XML sitemap]({{ base_path }}/sitemap.xml).

<h2>Pages</h2>
{% include archive-pages.html %}

{% if site.posts.size > 0 %}
  <h2>Posts</h2>
  {% for post in site.posts %}
    {% include archive-single.html %}
  {% endfor %}
{% endif %}

{% for collection in site.collections %}
  {% if collection.output != false and collection.label != "posts" and collection.docs.size > 0 %}
    <h2>{{ collection.label | capitalize }}</h2>
    {% for post in collection.docs %}
      {% include archive-single.html %}
    {% endfor %}
  {% endif %}
{% endfor %}
