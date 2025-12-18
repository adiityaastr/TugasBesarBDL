<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Order;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class OrderController extends Controller
{
    /**
     * Get user orders
     */
    public function index(Request $request)
    {
        $user = $request->user();

        $query = Order::with(['items.product', 'payment'])
            ->where('customer_id', $user->id);

        // Filter by status
        if ($request->has('status')) {
            $query->where('status', $request->status);
        }

        $orders = $query->orderBy('order_date', 'desc')
            ->paginate($request->get('per_page', 10));

        return response()->json([
            'orders' => $orders->items(),
            'pagination' => [
                'current_page' => $orders->currentPage(),
                'per_page' => $orders->perPage(),
                'total' => $orders->total(),
                'last_page' => $orders->lastPage(),
            ]
        ]);
    }

    /**
     * Get order by ID
     */
    public function show($id)
    {
        $user = request()->user();

        $order = Order::with(['items.product', 'payment', 'statusHistory', 'shipments'])
            ->where('id', $id)
            ->where('customer_id', $user->id)
            ->firstOrFail();

        return response()->json([
            'order' => $order
        ]);
    }

    /**
     * Create order
     */
    public function store(Request $request)
    {
        $user = $request->user();

        $request->validate([
            'shipping_address' => 'required|string',
            'items' => 'required|array|min:1',
            'items.*.product_id' => 'required|exists:product_products,id',
            'items.*.quantity' => 'required|integer|min:1',
        ]);

        // Convert items to JSON for database function
        $itemsJson = json_encode($request->items);

        // Use database function untuk create order
        $orderId = DB::selectOne("SELECT transaction_create_order(?, ?, ?) as id", [
            $user->id,
            $request->shipping_address,
            $itemsJson
        ]);

        $order = Order::with(['items.product', 'payment'])->find($orderId->id);

        return response()->json([
            'message' => 'Order created successfully',
            'order' => $order
        ], 201);
    }

    /**
     * Update order status
     */
    public function update(Request $request, $id)
    {
        $user = $request->user();

        $order = Order::where('id', $id)
            ->where('customer_id', $user->id)
            ->firstOrFail();

        $request->validate([
            'status' => 'required|in:pending,paid,processing,shipped,delivered,cancelled',
        ]);

        // Use database function untuk update status
        DB::statement("CALL transaction_update_order_status(?, ?)", [
            $id,
            $request->status
        ]);

        $order->refresh();
        $order->load(['items.product', 'payment']);

        return response()->json([
            'message' => 'Order updated successfully',
            'order' => $order
        ]);
    }

    /**
     * Cancel order
     */
    public function destroy($id)
    {
        $user = request()->user();

        $order = Order::where('id', $id)
            ->where('customer_id', $user->id)
            ->firstOrFail();

        if (in_array($order->status, ['delivered', 'cancelled'])) {
            return response()->json([
                'message' => 'Order cannot be cancelled'
            ], 400);
        }

        // Use database function untuk cancel
        DB::statement("CALL transaction_update_order_status(?, ?)", [
            $id,
            'cancelled'
        ]);

        return response()->json([
            'message' => 'Order cancelled successfully'
        ]);
    }
}
