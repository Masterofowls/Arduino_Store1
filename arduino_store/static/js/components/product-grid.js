import { LitElement, html, css } from 'lit';

export class ProductGrid extends LitElement {
  static styles = css`
    :host {
      display: block;
    }

    .container {
      max-width: 1280px;
      margin: 0 auto;
      padding: 3rem 1rem;
    }

    h2 {
      text-align: center;
      margin-bottom: 3rem;
      font-size: 2.25rem;
    }

    .filters {
      display: flex;
      gap: 1rem;
      margin-bottom: 2rem;
      flex-wrap: wrap;
    }

    .filter {
      display: flex;
      gap: 0.5rem;
      align-items: center;
    }

    .filter label {
      font-weight: 600;
      color: #374151;
    }

    .filter input,
    .filter select {
      padding: 0.5rem;
      border: 1px solid #d1d5db;
      border-radius: 0.375rem;
    }

    .grid {
      display: grid;
      grid-template-columns: repeat(auto-fill, minmax(250px, 1fr));
      gap: 2rem;
    }

    .loading {
      text-align: center;
      padding: 2rem;
      grid-column: 1 / -1;
    }

    .skeleton {
      background: linear-gradient(90deg, #e5e7eb 25%, #f3f4f6 50%, #e5e7eb 75%);
      background-size: 200% 100%;
      animation: pulse 2s infinite;
      height: 300px;
      border-radius: 0.5rem;
    }

    @media (max-width: 768px) {
      .grid {
        grid-template-columns: repeat(auto-fill, minmax(180px, 1fr));
        gap: 1rem;
      }

      .filters {
        flex-direction: column;
      }

      .filter {
        flex-direction: column;
      }
    }

    @keyframes pulse {
      0%, 100% {
        opacity: 1;
      }
      50% {
        opacity: 0.5;
      }
    }
  `;

  static properties = {
    products: { type: Array },
    loading: { type: Boolean },
    filters: { type: Object }
  };

  constructor() {
    super();
    this.products = [];
    this.loading = false;
    this.filters = {
      search: '',
      category: '',
      sortBy: 'newest'
    };
  }

  render() {
    return html`
      <div class="container">
        <h2>Our Products</h2>
        
        <div class="filters">
          <div class="filter">
            <label>Search:</label>
            <input 
              type="text" 
              placeholder="Search products..." 
              @input="${this._handleSearchChange}"
              .value="${this.filters.search}"
            >
          </div>
          <div class="filter">
            <label>Category:</label>
            <select @change="${this._handleCategoryChange}" .value="${this.filters.category}">
              <option value="">All Categories</option>
              <option value="microcontrollers">Microcontrollers</option>
              <option value="sensors">Sensors</option>
              <option value="displays">Displays</option>
              <option value="modules">Modules</option>
            </select>
          </div>
          <div class="filter">
            <label>Sort:</label>
            <select @change="${this._handleSortChange}" .value="${this.filters.sortBy}">
              <option value="newest">Newest</option>
              <option value="price-low">Price: Low to High</option>
              <option value="price-high">Price: High to Low</option>
              <option value="rating">Top Rated</option>
            </select>
          </div>
        </div>

        <div class="grid">
          ${this.loading ? html`
            ${[1,2,3,4,5,6,7,8].map(() => html`<div class="skeleton"></div>`)}
          ` : html`
            ${this.products.length > 0 ? this.products.map(product => html`
              <product-card
                .name="${product.name}"
                .price="${product.price}"
                .originalPrice="${product.originalPrice}"
                .image="${product.image}"
                .category="${product.category}"
                .rating="${product.rating}"
                .reviewCount="${product.reviewCount}"
                .stockStatus="${product.stockStatus}"
                .discount="${product.discount}"
                @add-to-cart="${this._handleAddToCart}"
              ></product-card>
            `) : html`
              <p style="grid-column: 1 / -1; text-align: center; color: #6b7280;">No products found</p>
            `}
          `}
        </div>
      </div>
    `;
  }

  _handleSearchChange(e) {
    this.filters.search = e.target.value;
    this._emitFiltersChange();
  }

  _handleCategoryChange(e) {
    this.filters.category = e.target.value;
    this._emitFiltersChange();
  }

  _handleSortChange(e) {
    this.filters.sortBy = e.target.value;
    this._emitFiltersChange();
  }

  _emitFiltersChange() {
    this.dispatchEvent(new CustomEvent('filters-change', {
      detail: this.filters,
      bubbles: true,
      composed: true
    }));
  }

  _handleAddToCart(e) {
    this.dispatchEvent(new CustomEvent('add-to-cart', {
      detail: e.detail,
      bubbles: true,
      composed: true
    }));
  }
}

customElements.define('product-grid', ProductGrid);
