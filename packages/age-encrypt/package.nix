{
  writeShellApplication,
  age,

  recipient,
}:

writeShellApplication {
  name = "age-encrypt";

  runtimeInputs = [
    age
  ];

  text = ''
    if [ "$#" -ne 1 ]; then
      echo "usage: age-encrypt <file>" >&2
      exit 1
    fi
    file="$1"
    out="$file.age"

    age -e -r "${recipient}" -o "$out" "$file"
  '';

  meta = {
    description = "Encrypt a file for the dotfiles age recipient, appending .age";
    mainProgram = "age-encrypt";
  };
}
