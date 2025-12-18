<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;

class UserController extends Controller
{
    /**
     * Get all users
     */
    public function index()
    {
        $users = User::with('profile')->get();

        return response()->json([
            'users' => $users,
            'count' => $users->count()
        ]);
    }

    /**
     * Get user by ID
     */
    public function show($id)
    {
        $user = User::with(['profile', 'roles'])->findOrFail($id);

        return response()->json([
            'user' => $user
        ]);
    }

    /**
     * Update user
     */
    public function update(Request $request, $id)
    {
        $user = User::findOrFail($id);

        $request->validate([
            'email' => 'sometimes|email|unique:user_users,email,' . $id,
            'password' => 'sometimes|string|min:6',
            'is_active' => 'sometimes|boolean',
        ]);

        // Use database function untuk update
        \DB::statement("CALL user_update_user(?, ?, ?)", [
            $id,
            $request->email ?? null,
            $request->is_active ?? null
        ]);

        if ($request->has('password')) {
            $user->password_hash = Hash::make($request->password);
            $user->save();
        }

        $user->refresh();

        return response()->json([
            'message' => 'User updated successfully',
            'user' => $user
        ]);
    }

    /**
     * Delete user (soft delete)
     */
    public function destroy($id)
    {
        // Use database function untuk delete
        \DB::statement("CALL user_delete_user(?)", [$id]);

        return response()->json([
            'message' => 'User deleted successfully'
        ]);
    }
}
