/* eslint-disable */
// AUTO-GENERATED — DO NOT EDIT
// Run migrations to regenerate.

export type Json =
  | string
  | number
  | boolean
  | null
  | { [key: string]: Json | undefined }
  | Json[]

export type Database = {
  // Allows to automatically instantiate createClient with right options
  // instead of createClient<Database, { PostgrestVersion: 'XX' }>(URL, KEY)
  __InternalSupabase: {
    PostgrestVersion: "14.15"
  }
  public: {
    Tables: {
      blocked_users: {
        Row: {
          blocked_id: string
          blocker_id: string
          created_at: string
        }
        Insert: {
          blocked_id: string
          blocker_id: string
          created_at?: string
        }
        Update: {
          blocked_id?: string
          blocker_id?: string
          created_at?: string
        }
        Relationships: []
      }
      contact_handles: {
        Row: {
          instagram: string | null
          other: string | null
          telegram: string | null
          updated_at: string | null
          user_id: string
          whatsapp: string | null
        }
        Insert: {
          instagram?: string | null
          other?: string | null
          telegram?: string | null
          updated_at?: string | null
          user_id: string
          whatsapp?: string | null
        }
        Update: {
          instagram?: string | null
          other?: string | null
          telegram?: string | null
          updated_at?: string | null
          user_id?: string
          whatsapp?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "contact_handles_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: true
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      contact_requests: {
        Row: {
          created_at: string | null
          id: string
          recipient_id: string | null
          requester_id: string
          resolved_at: string | null
          room_id: string
          status: string
        }
        Insert: {
          created_at?: string | null
          id?: string
          recipient_id?: string | null
          requester_id: string
          resolved_at?: string | null
          room_id: string
          status?: string
        }
        Update: {
          created_at?: string | null
          id?: string
          recipient_id?: string | null
          requester_id?: string
          resolved_at?: string | null
          room_id?: string
          status?: string
        }
        Relationships: [
          {
            foreignKeyName: "contact_requests_recipient_id_fkey"
            columns: ["recipient_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "contact_requests_requester_id_fkey"
            columns: ["requester_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "contact_requests_room_id_fkey"
            columns: ["room_id"]
            isOneToOne: false
            referencedRelation: "rooms"
            referencedColumns: ["id"]
          },
        ]
      }
      direct_threads: {
        Row: {
          created_at: string
          initiator_id: string
          resolved_at: string | null
          room_id: string
          status: string
          user_high: string
          user_low: string
        }
        Insert: {
          created_at?: string
          initiator_id: string
          resolved_at?: string | null
          room_id: string
          status?: string
          user_high: string
          user_low: string
        }
        Update: {
          created_at?: string
          initiator_id?: string
          resolved_at?: string | null
          room_id?: string
          status?: string
          user_high?: string
          user_low?: string
        }
        Relationships: [
          {
            foreignKeyName: "direct_threads_room_id_fkey"
            columns: ["room_id"]
            isOneToOne: true
            referencedRelation: "rooms"
            referencedColumns: ["id"]
          },
        ]
      }
      drop_replies: {
        Row: {
          created_at: string | null
          drop_id: string
          id: string
          room_id: string
          user_id: string
        }
        Insert: {
          created_at?: string | null
          drop_id: string
          id?: string
          room_id: string
          user_id: string
        }
        Update: {
          created_at?: string | null
          drop_id?: string
          id?: string
          room_id?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "drop_replies_drop_id_fkey"
            columns: ["drop_id"]
            isOneToOne: false
            referencedRelation: "drops"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "drop_replies_room_id_fkey"
            columns: ["room_id"]
            isOneToOne: false
            referencedRelation: "rooms"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "drop_replies_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      drops: {
        Row: {
          author_id: string
          body: string | null
          category: string
          created_at: string | null
          expires_at: string | null
          id: string
          lat: number
          lng: number
          reply_count: number
          title: string
        }
        Insert: {
          author_id: string
          body?: string | null
          category?: string
          created_at?: string | null
          expires_at?: string | null
          id?: string
          lat: number
          lng: number
          reply_count?: number
          title: string
        }
        Update: {
          author_id?: string
          body?: string | null
          category?: string
          created_at?: string | null
          expires_at?: string | null
          id?: string
          lat?: number
          lng?: number
          reply_count?: number
          title?: string
        }
        Relationships: [
          {
            foreignKeyName: "drops_author_id_fkey"
            columns: ["author_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      lost_found_items: {
        Row: {
          author_id: string
          body: string | null
          closed_at: string | null
          created_at: string
          id: string
          kind: string
          last_activity_at: string
          lat: number
          lng: number
          photo_path: string | null
          reply_count: number
          return_counterpart_id: string | null
          return_proposed_at: string | null
          return_proposed_by: string | null
          reunited_at: string | null
          status: string
          title: string
        }
        Insert: {
          author_id: string
          body?: string | null
          closed_at?: string | null
          created_at?: string
          id?: string
          kind: string
          last_activity_at?: string
          lat: number
          lng: number
          photo_path?: string | null
          reply_count?: number
          return_counterpart_id?: string | null
          return_proposed_at?: string | null
          return_proposed_by?: string | null
          reunited_at?: string | null
          status?: string
          title: string
        }
        Update: {
          author_id?: string
          body?: string | null
          closed_at?: string | null
          created_at?: string
          id?: string
          kind?: string
          last_activity_at?: string
          lat?: number
          lng?: number
          photo_path?: string | null
          reply_count?: number
          return_counterpart_id?: string | null
          return_proposed_at?: string | null
          return_proposed_by?: string | null
          reunited_at?: string | null
          status?: string
          title?: string
        }
        Relationships: []
      }
      lost_found_replies: {
        Row: {
          created_at: string
          id: string
          item_id: string
          room_id: string
          user_id: string
        }
        Insert: {
          created_at?: string
          id?: string
          item_id: string
          room_id: string
          user_id: string
        }
        Update: {
          created_at?: string
          id?: string
          item_id?: string
          room_id?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "lost_found_replies_item_id_fkey"
            columns: ["item_id"]
            isOneToOne: false
            referencedRelation: "lost_found_items"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "lost_found_replies_room_id_fkey"
            columns: ["room_id"]
            isOneToOne: false
            referencedRelation: "rooms"
            referencedColumns: ["id"]
          },
        ]
      }
      messages: {
        Row: {
          audio_path: string | null
          body: string | null
          created_at: string | null
          duration: number | null
          id: string
          kind: string
          reactions: Json
          room_id: string
          sender_id: string | null
        }
        Insert: {
          audio_path?: string | null
          body?: string | null
          created_at?: string | null
          duration?: number | null
          id?: string
          kind?: string
          reactions?: Json
          room_id: string
          sender_id?: string | null
        }
        Update: {
          audio_path?: string | null
          body?: string | null
          created_at?: string | null
          duration?: number | null
          id?: string
          kind?: string
          reactions?: Json
          room_id?: string
          sender_id?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "messages_room_id_fkey"
            columns: ["room_id"]
            isOneToOne: false
            referencedRelation: "rooms"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "messages_sender_id_fkey"
            columns: ["sender_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      otp_codes: {
        Row: {
          attempts: number
          code_hash: string
          created_at: string | null
          expires_at: string
          phone: string
        }
        Insert: {
          attempts?: number
          code_hash: string
          created_at?: string | null
          expires_at: string
          phone: string
        }
        Update: {
          attempts?: number
          code_hash?: string
          created_at?: string | null
          expires_at?: string
          phone?: string
        }
        Relationships: []
      }
      phone_directory: {
        Row: {
          phone_hash: string
          updated_at: string
          user_id: string
        }
        Insert: {
          phone_hash: string
          updated_at?: string
          user_id: string
        }
        Update: {
          phone_hash?: string
          updated_at?: string
          user_id?: string
        }
        Relationships: []
      }
      plate_claims: {
        Row: {
          claimant_id: string
          created_at: string | null
          evidence_path: string | null
          id: string
          lat: number | null
          lng: number | null
          room_key: string
          status: string
          verified_at: string | null
          verify_after: string
        }
        Insert: {
          claimant_id: string
          created_at?: string | null
          evidence_path?: string | null
          id?: string
          lat?: number | null
          lng?: number | null
          room_key: string
          status?: string
          verified_at?: string | null
          verify_after?: string
        }
        Update: {
          claimant_id?: string
          created_at?: string | null
          evidence_path?: string | null
          id?: string
          lat?: number | null
          lng?: number | null
          room_key?: string
          status?: string
          verified_at?: string | null
          verify_after?: string
        }
        Relationships: [
          {
            foreignKeyName: "plate_claims_claimant_id_fkey"
            columns: ["claimant_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      profiles: {
        Row: {
          created_at: string | null
          id: string
          phone_last4: string | null
          updated_at: string | null
          username: string
        }
        Insert: {
          created_at?: string | null
          id: string
          phone_last4?: string | null
          updated_at?: string | null
          username?: string
        }
        Update: {
          created_at?: string | null
          id?: string
          phone_last4?: string | null
          updated_at?: string | null
          username?: string
        }
        Relationships: []
      }
      room_join_requests: {
        Row: {
          created_at: string | null
          id: string
          resolved_at: string | null
          resolved_by: string | null
          room_id: string
          status: string
          user_id: string
        }
        Insert: {
          created_at?: string | null
          id?: string
          resolved_at?: string | null
          resolved_by?: string | null
          room_id: string
          status?: string
          user_id: string
        }
        Update: {
          created_at?: string | null
          id?: string
          resolved_at?: string | null
          resolved_by?: string | null
          room_id?: string
          status?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "room_join_requests_resolved_by_fkey"
            columns: ["resolved_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "room_join_requests_room_id_fkey"
            columns: ["room_id"]
            isOneToOne: false
            referencedRelation: "rooms"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "room_join_requests_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      room_members: {
        Row: {
          joined_at: string | null
          last_read_at: string | null
          room_id: string
          user_id: string
        }
        Insert: {
          joined_at?: string | null
          last_read_at?: string | null
          room_id: string
          user_id: string
        }
        Update: {
          joined_at?: string | null
          last_read_at?: string | null
          room_id?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "room_members_room_id_fkey"
            columns: ["room_id"]
            isOneToOne: false
            referencedRelation: "rooms"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "room_members_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      rooms: {
        Row: {
          created_at: string | null
          created_by: string | null
          drop_id: string | null
          expires_at: string | null
          id: string
          is_moderated: boolean
          kind: string
          label: string
          owner_id: string | null
          room_key: string
        }
        Insert: {
          created_at?: string | null
          created_by?: string | null
          drop_id?: string | null
          expires_at?: string | null
          id?: string
          is_moderated?: boolean
          kind?: string
          label?: string
          owner_id?: string | null
          room_key: string
        }
        Update: {
          created_at?: string | null
          created_by?: string | null
          drop_id?: string | null
          expires_at?: string | null
          id?: string
          is_moderated?: boolean
          kind?: string
          label?: string
          owner_id?: string | null
          room_key?: string
        }
        Relationships: [
          {
            foreignKeyName: "rooms_created_by_fkey"
            columns: ["created_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "rooms_owner_id_fkey"
            columns: ["owner_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
    }
    Views: {
      [_ in never]: never
    }
    Functions: {
      apply_plate_ownership: {
        Args: { p_owner: string; p_room_key: string }
        Returns: undefined
      }
      claim_plate: {
        Args: {
          p_evidence_path?: string
          p_lat?: number
          p_lng?: number
          p_room_key: string
        }
        Returns: {
          claimant_id: string
          created_at: string | null
          evidence_path: string | null
          id: string
          lat: number | null
          lng: number | null
          room_key: string
          status: string
          verified_at: string | null
          verify_after: string
        }
        SetofOptions: {
          from: "*"
          to: "plate_claims"
          isOneToOne: true
          isSetofReturn: false
        }
      }
      close_lost_found_item: {
        Args: { p_item_id: string }
        Returns: {
          author_id: string
          body: string | null
          closed_at: string | null
          created_at: string
          id: string
          kind: string
          last_activity_at: string
          lat: number
          lng: number
          photo_path: string | null
          reply_count: number
          return_counterpart_id: string | null
          return_proposed_at: string | null
          return_proposed_by: string | null
          reunited_at: string | null
          status: string
          title: string
        }
        SetofOptions: {
          from: "*"
          to: "lost_found_items"
          isOneToOne: true
          isSetofReturn: false
        }
      }
      confirm_lost_found_return: {
        Args: { p_item_id: string }
        Returns: {
          author_id: string
          body: string | null
          closed_at: string | null
          created_at: string
          id: string
          kind: string
          last_activity_at: string
          lat: number
          lng: number
          photo_path: string | null
          reply_count: number
          return_counterpart_id: string | null
          return_proposed_at: string | null
          return_proposed_by: string | null
          reunited_at: string | null
          status: string
          title: string
        }
        SetofOptions: {
          from: "*"
          to: "lost_found_items"
          isOneToOne: true
          isSetofReturn: false
        }
      }
      finalize_plate_claims: { Args: never; Returns: undefined }
      generate_username: { Args: never; Returns: string }
      get_room_contacts: {
        Args: { p_room_id: string }
        Returns: {
          instagram: string
          other: string
          telegram: string
          user_id: string
          username: string
          whatsapp: string
        }[]
      }
      is_room_member: { Args: { p_room_id: string }; Returns: boolean }
      is_room_owner: { Args: { p_room_id: string }; Returns: boolean }
      lookup_phones: {
        Args: { p_hashes: string[] }
        Returns: {
          phone_hash: string
          user_id: string
          username: string
        }[]
      }
      open_direct_room: {
        Args: { p_peer_id: string }
        Returns: {
          initiator_id: string
          room_id: string
          room_key: string
          status: string
        }[]
      }
      open_drop_thread: { Args: { p_drop_id: string }; Returns: string }
      open_lost_found_thread: { Args: { p_item_id: string }; Returns: string }
      pending_room_requests: {
        Args: { p_room_id: string }
        Returns: {
          created_at: string
          request_id: string
          user_id: string
          username: string
        }[]
      }
      propose_lost_found_return: {
        Args: { p_counterpart_id?: string; p_item_id: string }
        Returns: {
          author_id: string
          body: string | null
          closed_at: string | null
          created_at: string
          id: string
          kind: string
          last_activity_at: string
          lat: number
          lng: number
          photo_path: string | null
          reply_count: number
          return_counterpart_id: string | null
          return_proposed_at: string | null
          return_proposed_by: string | null
          reunited_at: string | null
          status: string
          title: string
        }
        SetofOptions: {
          from: "*"
          to: "lost_found_items"
          isOneToOne: true
          isSetofReturn: false
        }
      }
      reapply_room_access: { Args: { p_room_id: string }; Returns: string }
      register_phone_hash: {
        Args: { p_hash: string; p_user_id: string }
        Returns: undefined
      }
      reopen_lost_found_item: {
        Args: { p_item_id: string }
        Returns: {
          author_id: string
          body: string | null
          closed_at: string | null
          created_at: string
          id: string
          kind: string
          last_activity_at: string
          lat: number
          lng: number
          photo_path: string | null
          reply_count: number
          return_counterpart_id: string | null
          return_proposed_at: string | null
          return_proposed_by: string | null
          reunited_at: string | null
          status: string
          title: string
        }
        SetofOptions: {
          from: "*"
          to: "lost_found_items"
          isOneToOne: true
          isSetofReturn: false
        }
      }
      request_room_access: { Args: { p_room_id: string }; Returns: string }
      resolve_direct_request: {
        Args: { p_action: string; p_room_id: string }
        Returns: string
      }
      resolve_room_access: {
        Args: { p_approve: boolean; p_request_id: string }
        Returns: string
      }
      room_is_moderated: { Args: { p_room_id: string }; Returns: boolean }
      touch_lost_found_item: {
        Args: { p_item_id: string }
        Returns: {
          author_id: string
          body: string | null
          closed_at: string | null
          created_at: string
          id: string
          kind: string
          last_activity_at: string
          lat: number
          lng: number
          photo_path: string | null
          reply_count: number
          return_counterpart_id: string | null
          return_proposed_at: string | null
          return_proposed_by: string | null
          reunited_at: string | null
          status: string
          title: string
        }
        SetofOptions: {
          from: "*"
          to: "lost_found_items"
          isOneToOne: true
          isSetofReturn: false
        }
      }
      withdraw_lost_found_return: {
        Args: { p_item_id: string }
        Returns: {
          author_id: string
          body: string | null
          closed_at: string | null
          created_at: string
          id: string
          kind: string
          last_activity_at: string
          lat: number
          lng: number
          photo_path: string | null
          reply_count: number
          return_counterpart_id: string | null
          return_proposed_at: string | null
          return_proposed_by: string | null
          reunited_at: string | null
          status: string
          title: string
        }
        SetofOptions: {
          from: "*"
          to: "lost_found_items"
          isOneToOne: true
          isSetofReturn: false
        }
      }
    }
    Enums: {
      [_ in never]: never
    }
    CompositeTypes: {
      [_ in never]: never
    }
  }
}

type DatabaseWithoutInternals = Omit<Database, "__InternalSupabase">

type DefaultSchema = DatabaseWithoutInternals[Extract<keyof Database, "public">]

export type Tables<
  DefaultSchemaTableNameOrOptions extends
    | keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
        DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])
    : never = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
      DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])[TableName] extends {
      Row: infer R
    }
    ? R
    : never
  : DefaultSchemaTableNameOrOptions extends keyof (DefaultSchema["Tables"] &
        DefaultSchema["Views"])
    ? (DefaultSchema["Tables"] &
        DefaultSchema["Views"])[DefaultSchemaTableNameOrOptions] extends {
        Row: infer R
      }
      ? R
      : never
    : never

export type TablesInsert<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Insert: infer I
    }
    ? I
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Insert: infer I
      }
      ? I
      : never
    : never

export type TablesUpdate<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Update: infer U
    }
    ? U
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Update: infer U
      }
      ? U
      : never
    : never

export type Enums<
  DefaultSchemaEnumNameOrOptions extends
    | keyof DefaultSchema["Enums"]
    | { schema: keyof DatabaseWithoutInternals },
  EnumName extends DefaultSchemaEnumNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"]
    : never = never,
> = DefaultSchemaEnumNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"][EnumName]
  : DefaultSchemaEnumNameOrOptions extends keyof DefaultSchema["Enums"]
    ? DefaultSchema["Enums"][DefaultSchemaEnumNameOrOptions]
    : never

export type CompositeTypes<
  PublicCompositeTypeNameOrOptions extends
    | keyof DefaultSchema["CompositeTypes"]
    | { schema: keyof DatabaseWithoutInternals },
  CompositeTypeName extends PublicCompositeTypeNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"]
    : never = never,
> = PublicCompositeTypeNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"][CompositeTypeName]
  : PublicCompositeTypeNameOrOptions extends keyof DefaultSchema["CompositeTypes"]
    ? DefaultSchema["CompositeTypes"][PublicCompositeTypeNameOrOptions]
    : never

export const Constants = {
  public: {
    Enums: {},
  },
} as const
