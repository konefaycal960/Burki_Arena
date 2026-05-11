import { createClient } from '@/lib/supabase/client';
import type { Prompt, PromptInsert, PromptUpdate } from '@/lib/types/database.types';

export class PromptsService {
  private supabase = createClient();

  async getPublicPrompts(category?: string) {
    let query = this.supabase
      .from('prompts')
      .select(`
        *,
        profiles (
          full_name,
          avatar_url
        )
      `)
      .eq('is_public', true)
      .order('created_at', { ascending: false });

    if (category && category !== 'all') {
      query = query.eq('category', category);
    }

    const { data, error } = await query;
    if (error) throw error;
    return data;
  }

  async getPromptById(id: string) {
    const { data, error } = await this.supabase
      .from('prompts')
      .select(`
        *,
        profiles (
          full_name,
          avatar_url,
          email
        )
      `)
      .eq('id', id)
      .single();

    if (error) throw error;

    await this.incrementViews(id);
    return data;
  }

  async searchPrompts(query: string) {
    const { data, error } = await this.supabase
      .from('prompts')
      .select(`
        *,
        profiles (
          full_name,
          avatar_url
        )
      `)
      .eq('is_public', true)
      .or(`title.ilike.%${query}%,description.ilike.%${query}%`)
      .order('created_at', { ascending: false });

    if (error) throw error;
    return data;
  }

  async createPrompt(prompt: PromptInsert) {
    const { data: { user } } = await this.supabase.auth.getUser();

    if (!user) throw new Error('Utilisateur non authentifié');

    const { data, error } = await this.supabase
      .from('prompts')
      .insert({
        ...prompt,
        user_id: user.id,
      })
      .select()
      .single();

    if (error) throw error;
    return data;
  }

  async updatePrompt(id: string, updates: PromptUpdate) {
    const { data, error } = await this.supabase
      .from('prompts')
      .update({
        ...updates,
        updated_at: new Date().toISOString(),
      })
      .eq('id', id)
      .select()
      .single();

    if (error) throw error;
    return data;
  }

  async deletePrompt(id: string) {
    const { error } = await this.supabase
      .from('prompts')
      .delete()
      .eq('id', id);

    if (error) throw error;
  }

  async getUserPrompts() {
    const { data: { user } } = await this.supabase.auth.getUser();

    if (!user) throw new Error('Utilisateur non authentifié');

    const { data, error } = await this.supabase
      .from('prompts')
      .select('*')
      .eq('user_id', user.id)
      .order('created_at', { ascending: false });

    if (error) throw error;
    return data;
  }

  private async incrementViews(id: string) {
    await this.supabase.rpc('increment_views', {
      prompt_id: id
    });
  }

  async likePrompt(promptId: string) {
    const { data: { user } } = await this.supabase.auth.getUser();

    if (!user) throw new Error('Utilisateur non authentifié');

    const { data: existingLike } = await this.supabase
      .from('prompt_likes')
      .select('id')
      .eq('user_id', user.id)
      .eq('prompt_id', promptId)
      .single();

    if (existingLike) {
      await this.supabase
        .from('prompt_likes')
        .delete()
        .eq('user_id', user.id)
        .eq('prompt_id', promptId);

      await this.supabase.rpc('decrement_likes', { prompt_id: promptId });

      return { liked: false };
    } else {
      await this.supabase
        .from('prompt_likes')
        .insert({
          user_id: user.id,
          prompt_id: promptId,
        });

      await this.supabase.rpc('increment_likes', { prompt_id: promptId });

      return { liked: true };
    }
  }

  async hasUserLiked(promptId: string) {
    const { data: { user } } = await this.supabase.auth.getUser();

    if (!user) return false;

    const { data } = await this.supabase
      .from('prompt_likes')
      .select('id')
      .eq('user_id', user.id)
      .eq('prompt_id', promptId)
      .single();

    return !!data;
  }

  async getTrendingPrompts(limit = 10) {
    const { data, error } = await this.supabase
      .from('prompts')
      .select(`
        *,
        profiles (
          full_name,
          avatar_url
        )
      `)
      .eq('is_public', true)
      .order('likes_count', { ascending: false })
      .order('views_count', { ascending: false })
      .limit(limit);

    if (error) throw error;
    return data;
  }
}