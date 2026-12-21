<?php

return [
    /*
    |--------------------------------------------------------------------------
    | Batas Waktu Pesanan (dalam menit)
    |--------------------------------------------------------------------------
    */
    'batas_respons_menit'  => (int) env('PESANAN_BATAS_RESPONS_MENIT', 15),
    'toleransi_siap_menit' => (int) env('PESANAN_TOLERANSI_SIAP_MENIT', 10),
];
