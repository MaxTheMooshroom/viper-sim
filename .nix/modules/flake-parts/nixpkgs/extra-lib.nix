{ lib, ... }:
let
  #? removeAttrByPath :: Set -> [ String ] -> Set;
  removeAttrByPath =
    set: path:
    removeAttrsByPath set (lib.init path) [(lib.last path)]
    ;

  #? removeAttrByPath :: Set -> [ String ] -> Set;
  removeAttrsByPath =
    let
      build-op =
        acc: name:
        {
          inherit name;
          value = builtins.getAttr name acc.value;
          prev = acc;
        }
        ;

      merge-op =
        root:
        { prev, name, value }:
        if    prev == root
        then  prev // { ${name} = value; }
        else
          merge-op
            root
            (prev // { value = prev.value // { ${name} = value; }; })
        ;
    in
      set: path: attrs:
      let
        len = builtins.length path;
        head = builtins.head path;

        cases =
          {
            "0" = set;
            "1" = removeAttrs set path;
            "2" = set // { ${head} = removeAttrs set.${head} (builtins.tail path); };
          }
          ;

        fallback =
          let
            last = builtins.foldl' build-op { name = head; prev = set; value = set.${head}; } (builtins.tail path);
          in
            merge-op set (last // { value = removeAttrs last.value attrs; })
          ;
      in
        cases.${toString len} or fallback
    ;
in
  {
    inherit removeAttrByPath removeAttrsByPath;
  }
