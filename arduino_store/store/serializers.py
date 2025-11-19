from rest_framework import serializers
from .models import Category, Product, Review, Cart, CartItem, Order, OrderItem


class CategorySerializer(serializers.ModelSerializer):
    products_count = serializers.SerializerMethodField()

    class Meta:
        model = Category
        fields = ('id', 'name', 'slug', 'description', 'image', 'is_active', 'products_count', 'created_at')
        read_only_fields = ('id', 'created_at', 'products_count')

    def get_products_count(self, obj):
        return obj.products.filter(is_active=True).count()


class ProductDetailSerializer(serializers.ModelSerializer):
    category_name = serializers.CharField(source='category.name', read_only=True)
    discount_percentage = serializers.SerializerMethodField()
    current_price = serializers.DecimalField(max_digits=10, decimal_places=2, read_only=True)

    class Meta:
        model = Product
        fields = (
            'id', 'sku', 'name', 'slug', 'category', 'category_name', 'description',
            'short_description', 'price', 'discount_price', 'current_price', 'discount_percentage',
            'main_image', 'gallery_images', 'stock_quantity', 'stock_status', 'rating',
            'review_count', 'meta_title', 'meta_description', 'keywords', 'is_active',
            'is_featured', 'technical_specs', 'created_at', 'views_count'
        )
        read_only_fields = (
            'id', 'slug', 'created_at', 'views_count', 'rating', 'review_count',
            'current_price', 'discount_percentage'
        )

    def get_discount_percentage(self, obj):
        return obj.get_discount_percentage


class ProductListSerializer(serializers.ModelSerializer):
    category_name = serializers.CharField(source='category.name', read_only=True)
    discount_percentage = serializers.SerializerMethodField()
    current_price = serializers.DecimalField(max_digits=10, decimal_places=2, read_only=True)

    class Meta:
        model = Product
        fields = (
            'id', 'name', 'slug', 'category', 'category_name', 'short_description',
            'price', 'discount_price', 'current_price', 'discount_percentage',
            'main_image', 'stock_status', 'rating', 'review_count', 'is_featured'
        )
        read_only_fields = fields

    def get_discount_percentage(self, obj):
        return obj.get_discount_percentage


class ReviewSerializer(serializers.ModelSerializer):
    user_name = serializers.CharField(source='user.get_full_name', read_only=True)
    user_avatar = serializers.SerializerMethodField()

    class Meta:
        model = Review
        fields = (
            'id', 'product', 'user', 'user_name', 'user_avatar', 'title', 'content',
            'rating', 'is_verified_purchase', 'helpful_count', 'created_at'
        )
        read_only_fields = ('id', 'user', 'helpful_count', 'created_at')

    def get_user_avatar(self, obj):
        # Placeholder for user avatar URL
        return None


class CartItemSerializer(serializers.ModelSerializer):
    product = ProductListSerializer(read_only=True)
    product_id = serializers.UUIDField(write_only=True)
    total = serializers.SerializerMethodField()

    class Meta:
        model = CartItem
        fields = ('id', 'product', 'product_id', 'quantity', 'total', 'added_at')
        read_only_fields = ('id', 'added_at')

    def get_total(self, obj):
        return obj.get_total()


class CartSerializer(serializers.ModelSerializer):
    items = CartItemSerializer(many=True, read_only=True)
    total_items = serializers.IntegerField(read_only=True)
    total_price = serializers.SerializerMethodField()

    class Meta:
        model = Cart
        fields = ('id', 'user', 'items', 'total_items', 'total_price', 'created_at', 'updated_at')
        read_only_fields = ('id', 'user', 'created_at', 'updated_at')

    def get_total_price(self, obj):
        return float(obj.total_price)


class OrderItemSerializer(serializers.ModelSerializer):
    product_name = serializers.CharField(source='product.name', read_only=True)

    class Meta:
        model = OrderItem
        fields = ('id', 'product', 'product_name', 'quantity', 'price_at_purchase', 'total')
        read_only_fields = fields


class OrderSerializer(serializers.ModelSerializer):
    items = OrderItemSerializer(many=True, read_only=True)
    user_name = serializers.CharField(source='user.get_full_name', read_only=True)

    class Meta:
        model = Order
        fields = (
            'id', 'order_number', 'user', 'user_name', 'status', 'payment_status',
            'shipping_address', 'billing_address', 'subtotal', 'tax', 'shipping_cost',
            'total_amount', 'items', 'payment_method', 'transaction_id', 'tracking_number',
            'created_at', 'updated_at', 'shipped_at', 'delivered_at'
        )
        read_only_fields = (
            'id', 'order_number', 'user', 'created_at', 'updated_at',
            'shipped_at', 'delivered_at'
        )
