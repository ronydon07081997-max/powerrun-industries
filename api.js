import { requireSupabase } from './supabase'

const db = () => requireSupabase()

export const authApi = {
  signIn: (email, password) => db().auth.signInWithPassword({ email, password }),
  signOut: () => db().auth.signOut(),
  session: () => db().auth.getSession(),
  onAuthStateChange: (callback) => db().auth.onAuthStateChange(callback),
}

export const categoryApi = {
  list: () => db().from('categories').select('*, subcategories(*)').order('sort_order'),
  create: (category) => db().from('categories').insert(category).select().single(),
  update: (id, category) => db().from('categories').update(category).eq('id', id).select().single(),
  remove: (id) => db().from('categories').delete().eq('id', id),
  createSubcategory: (subcategory) => db().from('subcategories').insert(subcategory).select().single(),
  updateSubcategory: (id, subcategory) => db().from('subcategories').update(subcategory).eq('id', id).select().single(),
  removeSubcategory: (id) => db().from('subcategories').delete().eq('id', id),
}

export const productApi = {
  list: () => db().from('products').select('*, categories(*), subcategories(*), product_images(*), product_specs(*)').order('created_at', { ascending: false }),
  get: (id) => db().from('products').select('*, categories(*), subcategories(*), product_images(*), product_specs(*)').eq('id', id).single(),
  create: (product) => db().from('products').insert(product).select().single(),
  update: (id, product) => db().from('products').update(product).eq('id', id).select().single(),
  remove: (id) => db().from('products').delete().eq('id', id),
  saveSpecs: async (productId, specs) => {
    const client = db()
    const { error: deleteError } = await client.from('product_specs').delete().eq('product_id', productId)
    if (deleteError) return { error: deleteError }
    if (!specs.length) return { data: [] }
    return client.from('product_specs').insert(specs.map((spec, index) => ({ ...spec, product_id: productId, sort_order: index }))).select()
  },
  saveImages: async (productId, images) => {
    const client = db()
    const { error: deleteError } = await client.from('product_images').delete().eq('product_id', productId)
    if (deleteError) return { error: deleteError }
    if (!images.length) return { data: [] }
    return client.from('product_images').insert(images.map((image, index) => ({ ...image, product_id: productId, sort_order: index, is_primary: index === 0 ? image.is_primary ?? true : Boolean(image.is_primary) }))).select()
  },
}

export const enquiryApi = {
  createOrder: (order) => db().from('orders').insert(order).select().single(),
  createDealerEnquiry: (enquiry) => db().from('dealer_enquiries').insert(enquiry).select().single(),
  createWarrantyRegistration: (registration) => db().from('warranty_registrations').insert(registration).select().single(),
  createServiceRequest: (request) => db().from('service_requests').insert(request).select().single(),
}
