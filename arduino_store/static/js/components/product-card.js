import { LitElement, html, css } from 'lit';

export class ProductCard extends LitElement {
  static styles = css`
    :host {
      display: block;
    }

    .card {
      background: white;
      border-radius: 0.75rem;
      overflow: hidden;
      box-shadow: 0 4px 6px rgba(0, 0, 0, 0.1);
      transition: all 0.3s ease;
      cursor: pointer;
    }

    .card:hover {
      transform: translateY(-8px);
      box-shadow: 0 20px 25px rgba(0, 0, 0, 0.15);
    }

    .image-container {
      width: 100%;
      height: 200px;
      background: #f3f4f6;
      overflow: hidden;
      position: relative;
    }

    .image-container img {
      width: 100%;
      height: 100%;
      object-fit: cover;
    }

    .badge {
      position: absolute;
      top: 1rem;
      right: 1rem;
      background: #ef4444;
      color: white;
      padding: 0.25rem 0.75rem;
      border-radius: 2rem;
      font-size: 0.75rem;
      font-weight: 700;
    }

    .content {
      padding: 1.5rem;
    }

    .category {
      color: #6b7280;
      font-size: 0.875rem;
      font-weight: 600;
      text-transform: uppercase;
      margin-bottom: 0.5rem;
    }

    h3 {
      font-size: 1.125rem;
      margin-bottom: 0.5rem;
      height: 3rem;
      overflow: hidden;
      text-overflow: ellipsis;
      display: -webkit-box;
      -webkit-line-clamp: 2;
      -webkit-box-orient: vertical;
    }

    .description {
      color: #6b7280;
      font-size: 0.875rem;
      margin-bottom: 1rem;
      height: 2.5rem;
      overflow: hidden;
      text-overflow: ellipsis;
      display: -webkit-box;
      -webkit-line-clamp: 2;
      -webkit-box-orient: vertical;
    }

    .rating {
      display: flex;
      align-items: center;
      gap: 0.5rem;
      margin-bottom: 1rem;
      color: #f59e0b;
      font-size: 0.875rem;
    }

    .price-section {
      display: flex;
      align-items: center;
      gap: 0.5rem;
      margin-bottom: 1rem;
    }

    .price {
      font-size: 1.25rem;
      font-weight: 700;
      color: #2563eb;
    }

    .original-price {
      font-size: 0.875rem;
      color: #9ca3af;
      text-decoration: line-through;
    }

    .stock-status {
      display: inline-block;
      padding: 0.25rem 0.75rem;
      border-radius: 0.25rem;
      font-size: 0.75rem;
      font-weight: 600;
      margin-bottom: 1rem;
    }

    .stock-status.in-stock {
      background: #d1fae5;
      color: #047857;
    }

    .stock-status.low-stock {
      background: #fef3c7;
      color: #b45309;
    }

    .stock-status.out-of-stock {
      background: #fee2e2;
      color: #dc2626;
    }

    button {
      width: 100%;
      padding: 0.75rem;
      background: #2563eb;
      color: white;
      border: none;
      border-radius: 0.5rem;
      font-weight: 600;
      cursor: pointer;
      transition: all 0.3s ease;
    }

    button:hover {
      background: #1e40af;
    }

    button:disabled {
      background: #9ca3af;
      cursor: not-allowed;
    }
  `;

  static properties = {
    name: { type: String },
    price: { type: Number },
    originalPrice: { type: Number },
    image: { type: String },
    category: { type: String },
    rating: { type: Number },
    reviewCount: { type: Number },
    stockStatus: { type: String },
    discount: { type: Number }
  };

  constructor() {
    super();
    this.name = 'Product Name';
    this.price = 0;
    this.originalPrice = 0;
    this.image = '';
    this.category = '';
    this.rating = 0;
    this.reviewCount = 0;
    this.stockStatus = 'in_stock';
    this.discount = 0;
  }

  render() {
    const stockText = this.stockStatus === 'in_stock' ? 'In Stock' : 
                      this.stockStatus === 'low_stock' ? 'Low Stock' : 'Out of Stock';

    return html`
      <div class="card">
        <div class="image-container">
          <img src="${this.image}" alt="${this.name}" loading="lazy">
          ${this.discount ? html`<div class="badge">-${this.discount}%</div>` : ''}
        </div>
        <div class="content">
          <div class="category">${this.category}</div>
          <h3>${this.name}</h3>
          <div class="rating">
            ${'⭐'.repeat(Math.round(this.rating))} (${this.reviewCount} reviews)
          </div>
          <div class="price-section">
            <span class="price">$${this.price.toFixed(2)}</span>
            ${this.originalPrice ? html`<span class="original-price">$${this.originalPrice.toFixed(2)}</span>` : ''}
          </div>
          <div class="stock-status ${this.stockStatus}">${stockText}</div>
          <button ?disabled="${this.stockStatus === 'out_of_stock'}" @click="${this._addToCart}">
            ${this.stockStatus === 'out_of_stock' ? 'Out of Stock' : 'Add to Cart'}
          </button>
        </div>
      </div>
    `;
  }

  _addToCart() {
    this.dispatchEvent(new CustomEvent('add-to-cart', {
      detail: { name: this.name, price: this.price },
      bubbles: true,
      composed: true
    }));
  }
}

customElements.define('product-card', ProductCard);
