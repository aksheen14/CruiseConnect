"""
Middleware between the frontend and the database. 
Open/closes database, fetches/writes information, and returns errors 
"""
import sqlite3 as sq
import os 

class DatabaseManager():
    """
    Manages connecting, reading, writing, and disconnecting to database
    create -> connect -> read/write -> close 
    """

    def __init__(self):
        self._conn = None

    def check_conn(self):
        """ 
        Helper function that checks connection to database. Raises error if there is not one.
        
        Raises:
            sqlite3.Error: db connection doesn't exist
        """
        if self._conn is None:
            raise sq.Error("There is no db connection, run connect(db)")

    def connect(self, db):
        """ 
        Connects to the db, turns on foreign keys, and columns can be looked up by name. 

        Args:
            db: db file path

        Raises:
            sqlite3.Error: db file doesn't exist
        """
     #1) connect to db
        if not os.path.isfile(db):
            raise sq.Error(f"The db file, {db} does not exist")

        # 2) store connection in self._conn
        self._conn = sq.connect(db)
        
     #3) turn on foreign keys
        self._conn.execute("PRAGMA foreign_keys = ON")

     #4) set row_factory so columns can be looked up by name)
        self._conn.row_factory = sq.Row



    def read(self, sql, params=()) -> list:
        """ 
        Returns all rows from database for SELECT. Values can be looked up by column name

        Args:
            sql: sql query to run
            params: optional tuple for placeholder "?" in order

        Returns:
            list of sqlite3 rows fetched from database.

        Raises:
            sqlite3.Error: db connection doesn't exist
            sqlite3.Error: sql has a typo or names table that doesn't exist
        """
       # 1) check connection is active
        self.check_conn()

       # 2) get a cursor from self._conn
        cur = self._conn.cursor()

       # 3) execute the sql with the params
        cur.execute(sql, params)

       # 4) fetch all rows and return them
        return cur.fetchall()

    def write(self, sql, params=()) -> int: 
        """ 
        Writes to database for UPDATE, INSERT, DELETE. If returns 0, then no rows matched the conditions. Changes are rolled back first

        Args:
            sql: sql query to run
            params: optional tuple for values in query

        Returns:
            number of rows changed in database

        Raises:
            sqlite3.Error: db connection doesn't exist
            sqlite3.IntegrityError: integrity errors (e.g. constaint failures)
            sqlite3.Error: sql has a typo or names table that doesn't exist
        """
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
    
    def close(self):
        """ 
        Closes connection to database. Gracefully exits if connection is already closed.
        """

        # 1) if the connection is active:
        if self._conn is None:
            return

        # close self._conn
        self._conn.close()
        
        # set self._conn to None
        self._conn = None
