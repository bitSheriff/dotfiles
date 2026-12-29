{ lib, ... }:
{
  programs.nvf.settings.vim.autocmds = [
    # Per-language indentation overrides. The global default in ./default.nix
    # is 4 spaces; Nix (matching nixfmt's output) uses 2.
    {
      event = [ "FileType" ];
      pattern = [ "nix" ];
      desc = "Use 2-space indentation for Nix files";
      callback = lib.generators.mkLuaInline ''
        function()
          vim.bo.shiftwidth = 2
          vim.bo.tabstop = 2
          vim.bo.softtabstop = 2
        end
      '';
    }

    # Trim trailing whitespace on save for Markdown files via mini.trailspace
    # (enabled in ./default.nix).
    {
      event = [ "BufWritePre" ];
      pattern = [
        "*.md"
        "*.markdown"
      ];
      desc = "Trim trailing whitespace on save for Markdown files";
      callback = lib.generators.mkLuaInline ''
        function()
          require("mini.trailspace").trim()
        end
      '';
    }
  ];
}
