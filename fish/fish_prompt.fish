function fish_prompt
    set_color 8C8C8C
    printf '%s ' (prompt_pwd)
    set_color red   # rojo de la paleta: en Konsole lo hace girar neongrid-konsole-rgb
    printf '› '
    set_color normal
end
