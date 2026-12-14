<?php

return [
    'max_image_kb'  => (int) env('UPLOAD_MAX_IMAGE_KB', 2048),
    'allowed_mimes' => ['jpg', 'jpeg', 'png', 'webp'],
];
