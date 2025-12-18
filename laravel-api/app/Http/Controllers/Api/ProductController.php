<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Product;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class ProductController extends Controller
{
    /**
     * Get all products
     */
    public function index(Request $request)
    {
        $query = Product::with(['category', 'inventory'])->where('is_active', true);

        // Filter by category
        if ($request->has('category_id')) {
            $query->where('category_id', $request->category_id);
        }

        // Search
        if ($request->has('search')) {
            $query->where('name', 'like', '%' . $request->search . '%');
        }

        $products = $query->paginate($request->get('per_page', 15));

        return response()->json([
            'products' => $products->items(),
            'pagination' => [
                'current_page' => $products->currentPage(),
                'per_page' => $products->perPage(),
                'total' => $products->total(),
                'last_page' => $products->lastPage(),
            ]
        ]);
    }

    /**
     * Get product by ID
     */
    public function show($id)
    {
        $product = Product::with(['category', 'inventory', 'reviews'])->findOrFail($id);

        return response()->json([
            'product' => $product
        ]);
    }

    /**
     * Create product
     */
    public function store(Request $request)
    {
        $request->validate([
            'name' => 'required|string|max:200',
            'slug' => 'required|string|max:200|unique:product_products,slug',
            'description' => 'nullable|string',
            'price' => 'required|numeric|min:0',
            'sku' => 'required|string|max:50|unique:product_products,sku',
            'category_id' => 'required|exists:product_product_categories,id',
            'stock_quantity' => 'nullable|integer|min:0',
        ]);

        // Use database function untuk create product
        $productId = DB::selectOne("SELECT product_create_product(?, ?, ?, ?, ?, ?, ?) as id", [
            $request->name,
            $request->slug,
            $request->description ?? '',
            $request->price,
            $request->sku,
            $request->category_id,
            $request->stock_quantity ?? 0
        ]);

        $product = Product::with(['category', 'inventory'])->find($productId->id);

        return response()->json([
            'message' => 'Product created successfully',
            'product' => $product
        ], 201);
    }

    /**
     * Update product
     */
    public function update(Request $request, $id)
    {
        $product = Product::findOrFail($id);

        $request->validate([
            'name' => 'sometimes|string|max:200',
            'description' => 'nullable|string',
            'price' => 'sometimes|numeric|min:0',
            'stock_quantity' => 'nullable|integer|min:0',
        ]);

        // Use database function untuk update product
        DB::statement("CALL product_update_product(?, ?, ?, ?, ?)", [
            $id,
            $request->name ?? null,
            $request->description ?? null,
            $request->price ?? null,
            $request->stock_quantity ?? null
        ]);

        $product->refresh();
        $product->load(['category', 'inventory']);

        return response()->json([
            'message' => 'Product updated successfully',
            'product' => $product
        ]);
    }

    /**
     * Delete product (soft delete)
     */
    public function destroy($id)
    {
        // Use database function untuk delete
        DB::statement("CALL product_delete_product(?)", [$id]);

        return response()->json([
            'message' => 'Product deleted successfully'
        ]);
    }
}
