import { supabase } from "../integrations/supabase/client";

/**
 * Fetch all rows from a Supabase table using pagination.
 * @param table - Table name
 * @param columns - Columns to select (default '*')
 * @param pageSize - Number of rows per page (default 1000)
 * @param filters - Optional function to apply filters to the query
 * @returns Promise resolving to all rows
 */
export async function fetchAllRows<T = any>(
  table: string,
  columns: string = '*',
  pageSize: number = 2000,
  filters?: (query: any) => any
): Promise<T[]> {
  let allRows: T[] = [];
  let from = 0;
  let to = pageSize - 1;
  let hasMore = true;

  while (hasMore) {
    let query = supabase.from(table).select(columns).range(from, to);
    if (filters) {
      query = filters(query);
    }
    const { data, error } = await query;
    if (error) {
      console.error(`Error fetching rows from ${table}:`, error);
      throw error;
    }
    if (data && data.length > 0) {
      allRows = allRows.concat(data);
      if (data.length < pageSize) {
        hasMore = false;
      } else {
        from += pageSize;
        to += pageSize;
      }
    } else {
      hasMore = false;
    }
  }
  return allRows;
}
