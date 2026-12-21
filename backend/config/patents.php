<?php

return [
    // Un utente normale vede solo i depositi con data di priorità anteriore di N mesi.
    'normal_user_visibility_months' => env('NORMAL_USER_VISIBILITY_MONTHS', 18),
];