import sqlite3 as sq
from sqlite3 import Error

class DatabaseManager():

    def __init__(self):
        self._conn = None

    def check_conn(self):
        if self._conn is None:
            raise sq.Error

    def connect(self, db):
     #1) connect to db
        try:
        # 2) store connection in self._conn
            self._conn = sq.connect(db)
        except sq.Error:
            raise sq.Error

     #3) turn on foreign keys
        self._conn.execute("PRAGMA foreign_keys = ON")

     #(optional: set row_factory so columns can be looked up by name)
        self._conn.row_factory = sq.Row



    # read(sql, params) → list of rows:
    def read(self, sql, params) -> list:
       # 1) check connection is active
        self.check_conn()

       # 2) get a cursor from self._conn
        cur = self._conn.cursor()

       # 3) execute the sql with the params
        cur.execute(sql, params)

       # 4) fetch all rows and return them
        return cur.fetchall()

    # write(sql, params) → number of rows changed:
    def write(self, sql, params) -> int: 

        #1) check connection is active
        self.check_conn()
        
        #2) get a cursor from self._conn
        cur = self._conn.cursor()

        #3) try:
        try:
            #execute the sql with the params
            result = cur.execute(sql, params).rowcount

            #commit
            self._conn.commit()

            #return number of rows changed
            return result
        
        #if it fails:
        except sq.Error as e: 
            #rollback
            self._conn.rollback()

            #re-raise the error
            raise e
        
    # close():
    def close(self):

        # 1) if the connection is active:
        if self._conn is None:
            return

        # close self._conn
        self._conn.close()
        
        # set self._conn to None
        self._conn = None
