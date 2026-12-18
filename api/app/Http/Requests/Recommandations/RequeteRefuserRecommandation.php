<?php

namespace App\Http\Requests\Recommandations;

use Illuminate\Foundation\Http\FormRequest;

class RequeteRefuserRecommandation extends FormRequest
{
    public function authorize(): bool
    {
        return auth()->check();
    }

    public function rules(): array
    {
        return [
            'motif' => ['required', 'string', 'max:500'],
        ];
    }

    public function messages(): array
    {
        return [
            'motif.required' => 'Le motif du refus est obligatoire.',
        ];
    }
}
