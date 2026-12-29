(function (wp) {
  "use strict";
  const el = wp.element.createElement;
  const registerBlockType = wp.blocks.registerBlockType;
  const useBlockProps = wp.blockEditor.useBlockProps;
  const TextControl = wp.components.TextControl;

  registerBlockType("kantiai/listen-post", {
    edit: function (props) {
      const blockProps = useBlockProps({ className: "kanti-listen-player" });
      return el(
        "div",
        blockProps,
        el("strong", null, "Kanti Tiny: " + (props.attributes.label || "Listen to this post")),
        el(TextControl, {
          label: "Button label",
          value: props.attributes.label,
          onChange: (label) => props.setAttributes({ label }),
        })
      );
    },
    save: function () {
      return null;
    },
  });
})(window.wp);
