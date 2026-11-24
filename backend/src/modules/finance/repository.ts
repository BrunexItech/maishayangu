import type { PoolClient } from "pg";

export interface AccountRow {
  id: string;
  user_id: string;
  name: string;
  type: string;
  opening_balance_minor: string;
  currency: string;
}

export async function createAccount(
  client: PoolClient,
  userId: string,
  input: { name: string; type: string; openingBalanceMinor: number; currency: string },
): Promise<AccountRow> {
  const { rows } = await client.query<AccountRow>(
    `insert into finance_accounts (user_id, name, type, opening_balance_minor, currency)
     values ($1, $2, $3, $4, $5) returning *`,
    [userId, input.name, input.type, input.openingBalanceMinor, input.currency],
  );
  return rows[0]!;
}

export async function listAccounts(client: PoolClient, userId: string): Promise<AccountRow[]> {
  const { rows } = await client.query<AccountRow>(
    `select * from finance_accounts where user_id = $1 and archived_at is null order by created_at`,
    [userId],
  );
  return rows;
}

/**
 * Current balance = opening balance + signed sum of every non-deleted transaction
 * touching that account. Income and the receiving leg of a transfer add; expense,
 * fee and the sending leg of a transfer subtract (§5.4).
 */
export async function getAccountBalance(client: PoolClient, userId: string, accountId: string): Promise<number> {
  const { rows } = await client.query<{ balance: string }>(
    `select
       coalesce(a.opening_balance_minor, 0)
       + coalesce(sum(case
           when t.direction in ('income') then t.amount_minor
           when t.direction in ('expense','fee') then -t.amount_minor
           when t.direction = 'transfer' and t.account_id = a.id and t.amount_minor < 0 then t.amount_minor
           else 0
         end), 0) as balance
     from finance_accounts a
     left join transactions t on t.account_id = a.id and t.deleted_at is null and t.user_id = $1
     where a.id = $2 and a.user_id = $1
     group by a.opening_balance_minor`,
    [userId, accountId],
  );
  return rows[0] ? Number(rows[0].balance) : 0;
}

export interface CreateTransactionInput {
  accountId: string;
  direction: "income" | "expense" | "fee" | "transfer";
  amountMinor: number;
  currency: string;
  categoryId?: string;
  counterparty?: string;
  notes?: string;
  mpesaCode?: string;
  source: string;
  occurredAt: Date;
  transferPairId?: string;
}

export async function insertTransaction(
  client: PoolClient,
  userId: string,
  input: CreateTransactionInput,
) {
  const { rows } = await client.query(
    `insert into transactions
       (user_id, account_id, direction, amount_minor, currency, category_id, counterparty,
        notes, mpesa_code, source, imported_at, transfer_pair_id, occurred_at)
     values ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10, case when $10 <> 'manual' then now() else null end, $11, $12)
     returning *`,
    [
      userId,
      input.accountId,
      input.direction,
      input.amountMinor,
      input.currency,
      input.categoryId ?? null,
      input.counterparty ?? null,
      input.notes ?? null,
      input.mpesaCode ?? null,
      input.source,
      input.transferPairId ?? null,
      input.occurredAt,
    ],
  );
  return rows[0];
}

/**
 * §5.4: a transfer between the user's own accounts is written as two linked
 * legs (sender negative, receiver positive) sharing a transfer_pair_id, with
 * direction='transfer' on both so cash-flow queries exclude them automatically.
 */
export async function createTransferPair(
  client: PoolClient,
  userId: string,
  input: { fromAccountId: string; toAccountId: string; amountMinor: number; currency: string; notes?: string; occurredAt: Date },
) {
  const { rows: pairRows } = await client.query<{ id: string }>("select gen_random_uuid() as id");
  const pairId = pairRows[0]!.id;

  const outgoing = await insertTransaction(client, userId, {
    accountId: input.fromAccountId,
    direction: "transfer",
    amountMinor: -input.amountMinor,
    currency: input.currency,
    notes: input.notes,
    source: "manual",
    occurredAt: input.occurredAt,
    transferPairId: pairId,
  });

  const incoming = await insertTransaction(client, userId, {
    accountId: input.toAccountId,
    direction: "transfer",
    amountMinor: input.amountMinor,
    currency: input.currency,
    notes: input.notes,
    source: "manual",
    occurredAt: input.occurredAt,
    transferPairId: pairId,
  });

  return { outgoing, incoming, pairId };
}

export async function listTransactions(
  client: PoolClient,
  userId: string,
  filters: { accountId?: string; from?: Date; to?: Date; limit?: number } = {},
) {
  const conditions: string[] = ["user_id = $1", "deleted_at is null"];
  const params: unknown[] = [userId];

  if (filters.accountId) {
    params.push(filters.accountId);
    conditions.push(`account_id = $${params.length}`);
  }
  if (filters.from) {
    params.push(filters.from);
    conditions.push(`occurred_at >= $${params.length}`);
  }
  if (filters.to) {
    params.push(filters.to);
    conditions.push(`occurred_at <= $${params.length}`);
  }
  params.push(filters.limit ?? 200);

  const { rows } = await client.query(
    `select * from transactions where ${conditions.join(" and ")} order by occurred_at desc limit $${params.length}`,
    params,
  );
  return rows;
}

export async function existingMpesaCodes(client: PoolClient, userId: string): Promise<Set<string>> {
  const { rows } = await client.query<{ mpesa_code: string }>(
    `select mpesa_code from transactions where user_id = $1 and mpesa_code is not null`,
    [userId],
  );
  return new Set(rows.map((r) => r.mpesa_code));
}
