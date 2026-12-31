update j_extensions set enabled = 1 where element = 'kantilisten';
insert into j_content (id, title, alias, introtext, `fulltext`, state, catid, created, created_by, modified, publish_up, images, urls, attribs, version, access, metadata, metakey, metadesc, language, note)
values (1, 'Two cups of tea.', 'tea', '<p>Your tea is ready.<br>The <em>cup</em> is hot.</p><pre>do not read this code</pre><ul><li>First point.</li><li>Second point.</li></ul>', '',
        1, 2, now(), 1, now(), '2026-01-01', '{}', '{}', '{"show_author":"0","show_category":"0","show_publish_date":"0","show_hits":"0","show_item_navigation":"0"}', 1, 1, '{}', '', '', '*', '');
insert into j_workflow_associations (item_id, stage_id, extension) values (1, 1, 'com_content.article');
