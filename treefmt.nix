# Shared formatting policy for `nix fmt` and `nix flake check`.
{
  projectRootFile = "flake.nix";

  programs = {
    nixfmt.enable = true;
    shfmt.enable = true;
    yamlfmt.enable = true;
    mdformat.enable = true;
    jsonfmt.enable = true;
    ruff = {
      enable = true;
      format = true;
    };
  };

  settings = {
    global.excludes = [
      "result*"
      ".direnv/"
      "*.lock"
      ".github/workflows/*.yml"
      ".github/workflows/*.yaml"
      "*.png"
      "*.jpg"
      "*.jpeg"
      "*.gif"
      "*.ico"
      "*.svg"
      "*.pdf"
      "**/*.theme.css"
      "*.key"
      "*.pem"
      "*.crt"
    ];

    formatter.shfmt = {
      includes = [
        "*.sh"
        "*.bash"
      ];
      options = [
        "-i"
        "2"
        "-ci"
        "-sr"
      ];
    };
  };
}
