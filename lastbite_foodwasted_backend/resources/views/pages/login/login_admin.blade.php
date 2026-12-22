<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="csrf-token" content="{{ csrf_token() }}">

    <link rel="icon" type="image/png" href="{{ asset('images/lastbite_icon.png') }}">
    <title>Masuk Admin - LastBite</title>

    <link href="https://fonts.googleapis.com/css2?family=Nunito:wght@400;500;600;700;800&family=Poppins:wght@500;600;700;800&display=swap" rel="stylesheet">

    <link href="https://fonts.googleapis.com/css2?family=Material+Symbols+Outlined:opsz,wght,FILL,GRAD@20..48,300..400,0,0&display=swap" rel="stylesheet">

    @vite(['resources/css/app.css', 'resources/js/app.js'])

    <style>
        * {
            box-sizing: border-box;
        }

        body {
            font-family: 'Nunito', sans-serif;
            overflow-x: hidden;
        }

        .font-heading {
            font-family: 'Poppins', sans-serif;
        }

        .material-symbols-outlined {
            font-size: 20px;
            vertical-align: middle;
            font-variation-settings: 'wght' 300;
        }

        [x-cloak] {
            display: none !important;
        }

        /* Background */
        .login-background {
            position: relative;
            min-height: 100vh;
            overflow: hidden;
            background: #FFF3D5;
            display: flex;
            justify-content: center;
            align-items: center;
            padding: 50px 20px 130px;
        }

        /* Gelombang hijau */
        .green-wave {
            position: absolute;
            z-index: 1;
            bottom: -100px;
            left: -10%;
            width: 120%;
            height: 390px;
            background: #17632C;
            border-radius: 48% 52% 0 0 / 17% 20% 0 0;
            transform: rotate(-1deg);
        }

        /* Dekorasi makanan */
        .food-deco {
            position: absolute;
            z-index: 2;
            pointer-events: none;
            user-select: none;
            font-size: clamp(65px, 10vw, 145px);
            filter: drop-shadow(0 8px 5px rgba(0,0,0,0.12));
            line-height: 1;
        }

        .food-left {
            left: -15px;
            bottom: 150px;
            transform: rotate(-12deg);
        }

        .food-left-bottom {
            left: 150px;
            bottom: 85px;
            transform: rotate(10deg);
            font-size: 95px;
        }

        .food-right {
            right: -15px;
            bottom: 155px;
            transform: rotate(12deg);
        }

        .food-right-bottom {
            right: 170px;
            bottom: 85px;
            transform: rotate(-10deg);
            font-size: 90px;
        }

        .food-middle {
            left: 50%;
            bottom: 45px;
            transform: translateX(-50%);
            font-size: 60px;
            opacity: .85;
        }

        /* Sparkle */
        .sparkle {
            position: absolute;
            color: #F5A623;
            z-index: 0;
            font-size: 65px;
            pointer-events: none;
        }

        .sparkle-one {
            top: 35px;
            right: 12%;
        }

        .sparkle-two {
            top: 135px;
            right: 6%;
            font-size: 45px;
        }

        .sparkle-three {
            top: 80px;
            left: 10%;
            font-size: 40px;
        }

        /* Login Card */
        .login-card {
            position: relative;
            z-index: 10;
            width: 100%;
            max-width: 470px;
            padding: 42px 48px;
            background: #145C2B;
            border-radius: 18px;
            box-shadow:
                0 20px 45px rgba(0, 0, 0, 0.20),
                0 5px 15px rgba(0, 0, 0, 0.12);
        }

        .login-input {
            width: 100%;
            height: 57px;
            padding: 0 18px;
            border-radius: 50px;
            background: #4C9F5B;
            border: 1px solid rgba(255,255,255,0.15);
            color: white;
            font-size: 15px;
            font-family: 'Nunito', sans-serif;
            outline: none;
            transition: .25s ease;
        }

        .login-input::placeholder {
            color: rgba(255,255,255,0.8);
        }

        .login-input:focus {
            background: #58A866;
            border-color: rgba(255,255,255,0.6);
            box-shadow: 0 0 0 3px rgba(255,255,255,0.12);
        }

        .login-button {
            width: 100%;
            height: 52px;
            border-radius: 50px;
            background: #FFFDF8;
            color: #183B24;
            font-family: 'Poppins', sans-serif;
            font-size: 15px;
            font-weight: 700;
            transition: .25s ease;
        }

        .login-button:hover {
            background: #EAF3DE;
            transform: translateY(-2px);
        }

        .login-button:active {
            transform: translateY(0);
        }

        @media (max-width: 640px) {
            .login-background {
                padding: 35px 20px 120px;
            }

            .login-card {
                max-width: 420px;
                padding: 35px 25px;
                border-radius: 18px;
            }

            .green-wave {
                height: 270px;
                bottom: -80px;
            }

            .food-left {
                left: -20px;
                bottom: 95px;
                font-size: 70px;
            }

            .food-right {
                right: -15px;
                bottom: 100px;
                font-size: 70px;
            }

            .food-left-bottom,
            .food-right-bottom {
                display: none;
            }

            .food-middle {
                bottom: 30px;
                font-size: 42px;
            }

            .sparkle-one {
                right: 5%;
                top: 15px;
                font-size: 40px;
            }

            .sparkle-two {
                right: 2%;
                top: 100px;
                font-size: 30px;
            }

            .sparkle-three {
                left: 4%;
                top: 60px;
            }
        }
    </style>
</head>

<body>

<div class="login-background">

    {{-- Dekorasi Sparkle --}}
    <span class="sparkle sparkle-one">✦</span>
    <span class="sparkle sparkle-two">✧</span>
    <span class="sparkle sparkle-three">✦</span>

    {{-- Dekorasi Makanan Kiri --}}
    <div class="food-deco food-left">
        🥐
    </div>

    <div class="food-deco food-left-bottom">
        🍅
    </div>

    {{-- Dekorasi Makanan Kanan --}}
    <div class="food-deco food-right">
        🥗
    </div>

    <div class="food-deco food-right-bottom">
        🥕
    </div>

    <div class="food-deco food-middle">
        🍞
    </div>

    {{-- Gelombang Hijau --}}
    <div class="green-wave"></div>

    {{-- Login Card --}}
    <main class="login-card" x-data="{ show: false }">

        {{-- Logo --}}
        <div class="mb-5 flex justify-center">
            <div class="flex h-16 w-16 items-center justify-center rounded-2xl bg-[#FFFDF5] p-2 shadow-md">
                <img
                    src="{{ asset('images/lastbite_logo.png') }}"
                    alt="LastBite"
                    class="h-full w-full object-contain"
                >
            </div>
        </div>

        {{-- Heading --}}
        <div class="mb-8 text-center">
            <h1 class="font-heading text-[32px] font-bold text-white">
                Login
            </h1>

            <p class="mt-1 text-sm text-white/75">
                Admin Portal LastBite
            </p>
        </div>

        {{-- Error Alert --}}
        @if ($errors->any())
            <div class="mb-5 flex items-start gap-2 rounded-xl border border-red-300/30 bg-red-500/15 p-3 text-sm text-white">
                <span class="material-symbols-outlined text-red-200">
                    error
                </span>

                <span class="pt-0.5">
                    {{ $errors->first() }}
                </span>
            </div>
        @endif

        {{-- Form Login --}}
        <form
            method="POST"
            action="{{ route('admin.login.submit') }}"
            class="space-y-5"
        >
            @csrf

            {{-- Username --}}
            <div class="relative">

                <input
                    id="nama_pengguna"
                    type="text"
                    name="nama_pengguna"
                    value="{{ old('nama_pengguna') }}"
                    required
                    autofocus
                    autocomplete="off"
                    placeholder="Username"
                    class="login-input pr-12"
                >

                <span class="material-symbols-outlined pointer-events-none absolute right-5 top-1/2 -translate-y-1/2 text-white">
                    person
                </span>

            </div>

            {{-- Password --}}
            <div class="relative">

                <input
                    id="password"
                    :type="show ? 'text' : 'password'"
                    name="password"
                    required
                    autocomplete="current-password"
                    placeholder="Password"
                    class="login-input pr-12"
                >

                <button
                    type="button"
                    @click="show = !show"
                    class="absolute right-5 top-1/2 -translate-y-1/2 text-white/90 transition hover:text-white"
                    aria-label="Tampilkan atau sembunyikan kata sandi"
                >
                    <span
                        class="material-symbols-outlined"
                        x-text="show ? 'visibility_off' : 'lock'"
                    >
                        lock
                    </span>
                </button>

            </div>

            {{-- Tombol Login --}}
            <div class="pt-2">

                <button
                    type="submit"
                    class="login-button flex items-center justify-center gap-2"
                >
                    Masuk

                    <span class="material-symbols-outlined">
                        arrow_forward
                    </span>
                </button>

            </div>

        </form>

        {{-- Footer --}}
        <div class="mt-7 text-center">
            <p class="text-[11px] tracking-wide text-white/60">
                &copy; {{ date('Y') }} LastBite
            </p>

            <p class="mt-1 text-[11px] italic text-white/50">
                Less Food Waste, More Goodness.
            </p>
        </div>

    </main>

</div>

</body>
</html>