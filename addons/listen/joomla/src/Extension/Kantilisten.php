<?php

/**
 * @license GPL-2.0-or-later
 */

namespace KantiAI\Plugin\Content\Kantilisten\Extension;

defined('_JEXEC') or die;

use Joomla\CMS\Language\Text;
use Joomla\CMS\Plugin\CMSPlugin;
use Joomla\CMS\Uri\Uri;
use Joomla\Event\Event;
use Joomla\Event\SubscriberInterface;

/**
 * A button on each article that reads it aloud in the visitor's browser.
 */
final class Kantilisten extends CMSPlugin implements SubscriberInterface
{
    protected $autoloadLanguage = true;

    public static function getSubscribedEvents(): array
    {
        return ['onContentBeforeDisplay' => 'above', 'onContentAfterDisplay' => 'below'];
    }

    public function above(Event $event): void
    {
        $this->add($event, 'top');
    }

    public function below(Event $event): void
    {
        $this->add($event, 'bottom');
    }

    private function add(Event $event, string $place): void
    {
        $context = $event->getArgument('context');
        $article = $event->getArgument('subject');
        $app = $this->getApplication();

        if (
            $context !== 'com_content.article' || $place !== $this->params->get('place', 'top')
            || !$app->isClient('site') || $app->getInput()->getCmd('format', 'html') !== 'html' || $app->getInput()->getBool('print')
        ) {
            return;
        }

        $only = (array) $this->params->get('catid', []);

        if (array_filter($only) && !\in_array((int) $article->catid, array_map('intval', $only), true)) {
            return;
        }

        $assets = $app->getDocument()->getWebAssetManager();
        $assets->registerAndUseStyle('plg_content_kantilisten', 'plg_content_kantilisten/style.css', ['version' => '1.1.0']);
        $assets->registerAndUseScript('plg_content_kantilisten', 'plg_content_kantilisten/view.js', ['version' => '1.1.0'], ['defer' => true]);

        $files = Uri::root(true) . '/media/plg_content_kantilisten/js/';
        $data  = [
            'wasm'     => $files . 'kanti.wasm?1.1.0',
            'worker'   => $files . 'worker.js?1.1.0',
            'selector' => '.com-content-article, article, main',
            // The page's own heading, author, date, tags and links to other articles.
            'skip'     => '.com-content-article > .page-header:has(~ .page-header), .article-info, .pagenavigation, .com-content-article__navigation, .tags',
        ];

        foreach (['pause', 'resume', 'loading', 'playing', 'paused', 'finished', 'empty', 'failed'] as $word) {
            $data[$word] = Text::_('PLG_CONTENT_KANTILISTEN_' . strtoupper($word));
        }

        $safe = static fn ($text) => htmlspecialchars((string) $text, ENT_QUOTES, 'UTF-8');
        $html = '<div class="kanti-listen-player"';

        foreach ($data as $name => $value) {
            $html .= ' data-kanti-' . $name . '="' . $safe($value) . '"';
        }

        $html .= '><button type="button" class="kanti-listen-btn" data-kanti-play>' . $safe($this->params->get('button', 'Listen to this article')) . '</button>'
            . '<button type="button" class="kanti-listen-btn kanti-listen-stop" data-kanti-stop hidden>' . $safe(Text::_('PLG_CONTENT_KANTILISTEN_STOP')) . '</button>'
            . '<span class="kanti-listen-status" data-kanti-status role="status"></span></div>';

        if (method_exists($event, 'addResult')) {
            $event->addResult($html);

            return;
        }

        $event->setArgument('result', array_merge((array) $event->getArgument('result', []), [$html]));
    }
}
