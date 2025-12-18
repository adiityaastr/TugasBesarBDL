-- =====================================================
-- TRANSACTION EXAMPLES
-- Demonstrasi penggunaan BEGIN-COMMIT-ROLLBACK
-- =====================================================

-- =====================================================
-- Transaction Example 1: Complete Order Process
-- Membuat order baru dengan validasi stock dan payment
-- =====================================================

-- Example: Complete Order Transaction
DO $$
DECLARE
    v_order_id INTEGER;
    v_payment_id INTEGER;
    v_customer_id INTEGER := 1; -- Example customer ID
    v_product_id INTEGER := 1; -- Example product ID
    v_quantity INTEGER := 2;
    v_order_number VARCHAR(50);
BEGIN
    -- Start Transaction
    BEGIN
        -- Generate order number
        v_order_number := 'ORD-' || TO_CHAR(CURRENT_TIMESTAMP, 'YYYYMMDDHH24MISS') || '-' || LPAD(FLOOR(RANDOM() * 10000)::TEXT, 4, '0');
        
        -- Create order
        INSERT INTO transaction_schema.orders (
            order_number,
            customer_id,
            order_date,
            subtotal,
            total_amount,
            status,
            shipping_address
        ) VALUES (
            v_order_number,
            v_customer_id,
            CURRENT_TIMESTAMP,
            0, -- Will be calculated by trigger
            0, -- Will be calculated by trigger
            'pending',
            '123 Main Street, Jakarta'
        ) RETURNING id INTO v_order_id;
        
        RAISE NOTICE 'Order created with ID: %', v_order_id;
        
        -- Add order items (trigger will validate stock and reserve inventory)
        INSERT INTO transaction_schema.order_items (
            order_id,
            product_id,
            quantity,
            price
        ) VALUES (
            v_order_id,
            v_product_id,
            v_quantity,
            (SELECT price FROM product_schema.products WHERE id = v_product_id)
        );
        
        RAISE NOTICE 'Order item added';
        
        -- Process payment using stored procedure
        CALL transaction_schema.process_order_payment(
            v_order_id,
            1, -- payment_method_id
            (SELECT total_amount FROM transaction_schema.orders WHERE id = v_order_id),
            'TXN-' || v_order_number,
            NULL, -- OUT parameters
            NULL
        );
        
        RAISE NOTICE 'Payment processed';
        
        -- Commit transaction
        -- In DO block, transaction is auto-committed unless exception occurs
        RAISE NOTICE 'Transaction completed successfully';
        
    EXCEPTION
        WHEN OTHERS THEN
            -- Rollback transaction (implicit dalam DO block)
            RAISE NOTICE 'Transaction rolled back due to error: %', SQLERRM;
            RAISE;
    END;
END $$;

-- =====================================================
-- Transaction Example 2: Refund Process
-- Refund order dengan update inventory
-- =====================================================

-- Example: Refund Transaction
CREATE OR REPLACE FUNCTION payment_schema.process_refund_transaction(
    p_payment_id INTEGER,
    p_refund_amount DECIMAL,
    p_reason TEXT
)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_refund_id INTEGER;
    v_order_id INTEGER;
    v_payment_amount DECIMAL;
    v_payment_status VARCHAR(20);
BEGIN
    -- Start transaction (implicit dalam function)
    
    -- Get payment details
    SELECT order_id, amount, status 
    INTO v_order_id, v_payment_amount, v_payment_status
    FROM payment_schema.payments
    WHERE id = p_payment_id;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Payment tidak ditemukan';
    END IF;
    
    IF v_payment_status != 'completed' THEN
        RAISE EXCEPTION 'Payment belum completed, tidak dapat di-refund';
    END IF;
    
    IF p_refund_amount > v_payment_amount THEN
        RAISE EXCEPTION 'Refund amount tidak boleh melebihi payment amount';
    END IF;
    
    -- Create refund record
    INSERT INTO payment_schema.refunds (
        payment_id,
        amount,
        reason,
        status
    ) VALUES (
        p_payment_id,
        p_refund_amount,
        p_reason,
        'approved'
    ) RETURNING id INTO v_refund_id;
    
    -- Create payment transaction for refund
    INSERT INTO payment_schema.payment_transactions (
        payment_id,
        transaction_type,
        amount,
        status,
        gateway_response
    ) VALUES (
        p_payment_id,
        'refund',
        p_refund_amount,
        'completed',
        jsonb_build_object('refund_id', v_refund_id)
    );
    
    -- Update payment status
    UPDATE payment_schema.payments
    SET status = CASE 
        WHEN p_refund_amount = v_payment_amount THEN 'refunded'
        ELSE 'completed' -- Partial refund
    END,
    updated_at = CURRENT_TIMESTAMP
    WHERE id = p_payment_id;
    
    -- Update order status
    UPDATE transaction_schema.orders
    SET status = 'refunded',
        updated_at = CURRENT_TIMESTAMP
    WHERE id = v_order_id;
    
    -- Release reserved inventory and restore stock
    UPDATE product_schema.product_inventory pi
    SET reserved_quantity = GREATEST(0, reserved_quantity - oi.quantity),
        stock_quantity = stock_quantity + oi.quantity,
        updated_at = CURRENT_TIMESTAMP
    FROM transaction_schema.order_items oi
    WHERE oi.order_id = v_order_id
      AND pi.product_id = oi.product_id;
    
    -- Log status change
    INSERT INTO transaction_schema.order_status_history (
        order_id,
        status,
        notes
    ) VALUES (
        v_order_id,
        'refunded',
        'Refund processed: ' || p_reason
    );
    
    -- Commit transaction (implicit)
    RETURN v_refund_id;
    
EXCEPTION
    WHEN OTHERS THEN
        -- Rollback transaction (implicit)
        RAISE;
END;
$$;

COMMENT ON FUNCTION payment_schema.process_refund_transaction IS 'Process refund transaction with inventory restoration';

-- =====================================================
-- Transaction Example 3: Bulk Inventory Update
-- Update inventory untuk multiple products dengan transaction
-- =====================================================

-- Example: Bulk Inventory Update Transaction
DO $$
DECLARE
    v_product_record RECORD;
    v_success_count INTEGER := 0;
    v_error_count INTEGER := 0;
BEGIN
    -- Start transaction
    BEGIN
        -- Update inventory for multiple products
        FOR v_product_record IN 
            SELECT id, name FROM product_schema.products LIMIT 5
        LOOP
            BEGIN
                -- Simulate inventory restock
                UPDATE product_schema.product_inventory
                SET stock_quantity = stock_quantity + 10,
                    last_restocked_at = CURRENT_TIMESTAMP,
                    updated_at = CURRENT_TIMESTAMP
                WHERE product_id = v_product_record.id;
                
                IF FOUND THEN
                    v_success_count := v_success_count + 1;
                    RAISE NOTICE 'Updated inventory for product: %', v_product_record.name;
                ELSE
                    -- Create inventory record if not exists
                    INSERT INTO product_schema.product_inventory (
                        product_id,
                        stock_quantity,
                        last_restocked_at
                    ) VALUES (
                        v_product_record.id,
                        10,
                        CURRENT_TIMESTAMP
                    );
                    v_success_count := v_success_count + 1;
                    RAISE NOTICE 'Created inventory record for product: %', v_product_record.name;
                END IF;
                
            EXCEPTION
                WHEN OTHERS THEN
                    v_error_count := v_error_count + 1;
                    RAISE NOTICE 'Error updating product %: %', v_product_record.name, SQLERRM;
                    -- Continue dengan product berikutnya
            END;
        END LOOP;
        
        -- Commit transaction jika semua berhasil
        IF v_error_count = 0 THEN
            RAISE NOTICE 'Transaction completed: % products updated successfully', v_success_count;
        ELSE
            RAISE EXCEPTION 'Transaction failed: % errors occurred', v_error_count;
        END IF;
        
    EXCEPTION
        WHEN OTHERS THEN
            -- Rollback transaction
            RAISE NOTICE 'Transaction rolled back: %', SQLERRM;
            RAISE;
    END;
END $$;

-- =====================================================
-- Transaction Example 4: Order Cancellation
-- Cancel order dengan release inventory
-- =====================================================

CREATE OR REPLACE FUNCTION transaction_schema.cancel_order(
    p_order_id INTEGER,
    p_reason TEXT DEFAULT NULL
)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
DECLARE
    v_order_status VARCHAR(20);
    v_payment_status VARCHAR(20);
BEGIN
    -- Start transaction (implicit)
    
    -- Get order status
    SELECT status INTO v_order_status
    FROM transaction_schema.orders
    WHERE id = p_order_id;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Order tidak ditemukan';
    END IF;
    
    IF v_order_status IN ('cancelled', 'delivered', 'refunded') THEN
        RAISE EXCEPTION 'Order tidak dapat dibatalkan. Status saat ini: %', v_order_status;
    END IF;
    
    -- Check payment status
    SELECT status INTO v_payment_status
    FROM payment_schema.payments
    WHERE order_id = p_order_id;
    
    IF v_payment_status = 'completed' THEN
        RAISE EXCEPTION 'Order sudah dibayar, gunakan refund process';
    END IF;
    
    -- Release reserved inventory
    UPDATE product_schema.product_inventory pi
    SET reserved_quantity = GREATEST(0, reserved_quantity - oi.quantity),
        updated_at = CURRENT_TIMESTAMP
    FROM transaction_schema.order_items oi
    WHERE oi.order_id = p_order_id
      AND pi.product_id = oi.product_id;
    
    -- Update order status
    UPDATE transaction_schema.orders
    SET status = 'cancelled',
        updated_at = CURRENT_TIMESTAMP
    WHERE id = p_order_id;
    
    -- Cancel payment if exists
    UPDATE payment_schema.payments
    SET status = 'cancelled',
        updated_at = CURRENT_TIMESTAMP
    WHERE order_id = p_order_id
      AND status = 'pending';
    
    -- Log status change
    INSERT INTO transaction_schema.order_status_history (
        order_id,
        status,
        notes
    ) VALUES (
        p_order_id,
        'cancelled',
        COALESCE(p_reason, 'Order cancelled by system')
    );
    
    -- Commit transaction (implicit)
    RETURN TRUE;
    
EXCEPTION
    WHEN OTHERS THEN
        -- Rollback transaction (implicit)
        RAISE;
END;
$$;

COMMENT ON FUNCTION transaction_schema.cancel_order IS 'Cancel order and release reserved inventory';

