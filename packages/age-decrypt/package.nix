{
  writeShellApplication,
  age,

  identityPath,
}:

writeShellApplication {
  name = "age-decrypt";

  runtimeInputs = [
    age
  ];

  text = ''
    if [ "$#" -ne 1 ]; then
      echo "usage: age-decrypt <file.age>" >&2
      exit 1
    fi
    file="$1"
    out="''${file%.age}"

    if [ "$out" = "$file" ]; then
      echo "age-decrypt: expected a file ending in .age" >&2
      exit 1
    fi

    age -d -i "${identityPath}" -o "$out" "$file"
  '';

  meta = {
    description = "Decrypt an age-encrypted file, dropping the .age suffix";
    mainProgram = "age-decrypt";
  };
}
