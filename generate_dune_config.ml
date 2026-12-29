module C = Configurator.V1

let rec find_header = function
  | [] -> C.die "Could not locate the GLFW3 header."
  | hd :: tl ->
     let header_location = hd ^ "/GLFW/glfw3.h" in
     if Sys.file_exists header_location
     then header_location
     else find_header tl

let get_paths_from var_name =
  let separator = if Sys.win32 then ";" else ":" in
  try
    Sys.getenv var_name
    |> Str.(split_delim (regexp_string separator))
    |> List.map (function "" -> "." | path -> path)
  with Not_found -> []

let main c =
  begin match C.Pkg_config.get c with
  | None -> C.die "Could not query pkg-config."
  | Some config ->
     (C.Pkg_config.query_expr [@warning "-3"])
       ~package:"glfw3" ~expr:"glfw3 >= 3.5 glfw3 < 4.0~" config
  end |> function
  | None -> C.die "Pkg-config could not find the GLFW3 (>= 3.5 & < 4.0~) package."
  | Some glfw_config ->
     let include_paths =
       List.fold_right (fun cflag acc ->
           if String.length cflag < 2 || Str.first_chars cflag 2 <> "-I"
           then acc
           else Str.string_after cflag 2 :: acc
         ) glfw_config.cflags []
       @ get_paths_from "CPATH"
       @ get_paths_from "C_INCLUDE_PATH"
       @ ["/usr/include"]
     in
     C.Flags.write_sexp "glfw_header.sexp" [find_header include_paths];
     C.Flags.write_sexp "glfw_cflags.sexp" glfw_config.cflags;
     C.Flags.write_sexp "glfw_libs.sexp" glfw_config.libs

let () =
  C.main ~name:"generate_dune_config" main
