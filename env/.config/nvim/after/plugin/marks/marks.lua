require 'marks'.setup {
    default_mappings = false,
    builtin_marks = { ".", "<", ">", "^" },
    sign_priority = { lower = 10, upper = 15, builtin = 8, bookmark = 20 },
    mappings = {
        delete_line = "dm",
    },
}
