<?php

namespace App\Http\Requests\Auth;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class RegisterRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'name' => ['required', 'string', 'min:2', 'max:150'],
            'email' => ['required', 'string', 'email', 'max:180', 'unique:users,email'],
            'password' => ['required', 'string', 'min:8', 'confirmed'],
            'education_level' => ['required', Rule::in(['SMA', 'SMK'])],
            'grade_level' => ['required', Rule::in(['10', '11', '12'])],
            'school_name' => ['required', 'string', 'min:3', 'max:180'],
            'major_track' => ['nullable', 'string', 'max:100'],
        ];
    }
}
