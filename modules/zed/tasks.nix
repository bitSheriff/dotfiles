{
  config,
  pkgs,
  ...
}:

{

  home-manager.users.benjamin = {
    programs.zed-editor = {
      userTasks = [ ];
    };
  };

}
